# One big door for all customers
resource "aws_lb" "door" {
  name            = "fruit-shop"
  subnets         = values(aws_subnet.public)[*].id
  security_groups = [aws_security_group.door.id]
}

resource "aws_security_group" "door" {
  name   = "fruit-shop-door"
  vpc_id = aws_vpc.shop.id
}

resource "aws_vpc_security_group_ingress_rule" "customers" {
  security_group_id = aws_security_group.door.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "tcp"
  from_port         = 80
  to_port           = 80
}

resource "aws_vpc_security_group_egress_rule" "to_pods" {
  security_group_id = aws_security_group.door.id
  cidr_ipv4         = aws_vpc.shop.cidr_block
  ip_protocol       = "-1"
}

# The list of all "web" pods, from all nine clusters.
# Every 5 seconds, the door asks each pod: are you well?
resource "aws_lb_target_group" "web" {
  name                 = "fruit-shop-web"
  target_type          = "ip"
  port                 = 8080
  protocol             = "HTTP"
  vpc_id               = aws_vpc.shop.id
  deregistration_delay = 10

  health_check {
    path                = "/actuator/health/readiness"
    interval            = 5
    timeout             = 3
    healthy_threshold   = 2
    unhealthy_threshold = 2
  }
}

resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.door.arn
  port              = 80
  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.web.arn
  }
}
