# One small database for all clusters. So no order gets lost, if a cluster dies.
resource "random_password" "database" {
  length  = 24
  special = false
}

resource "aws_db_subnet_group" "private" {
  name       = "fruit-shop"
  subnet_ids = values(aws_subnet.private)[*].id
}

resource "aws_security_group" "database" {
  name   = "fruit-shop-database"
  vpc_id = aws_vpc.shop.id
}

resource "aws_vpc_security_group_ingress_rule" "from_clusters" {
  security_group_id = aws_security_group.database.id
  cidr_ipv4         = aws_vpc.shop.cidr_block
  ip_protocol       = "tcp"
  from_port         = 5432
  to_port           = 5432
}

resource "aws_db_instance" "shop" {
  identifier              = "fruit-shop"
  engine                  = "postgres"
  engine_version          = "18"
  instance_class          = "db.t4g.micro"
  allocated_storage       = 20
  storage_encrypted       = true
  db_name                 = "shop"
  username                = "shop"
  password                = random_password.database.result
  db_subnet_group_name    = aws_db_subnet_group.private.name
  vpc_security_group_ids  = [aws_security_group.database.id]
  publicly_accessible     = false
  backup_retention_period = 0    # only for practice! A company keeps backups.
  skip_final_snapshot     = true # also only for practice
}
