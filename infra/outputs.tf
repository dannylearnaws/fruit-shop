output "shop" {
  description = "The address of our shop"
  value       = "http://${aws_lb.door.dns_name}"
}

output "facts" {
  description = "Everything that connect.sh needs"
  sensitive   = true
  value = {
    shops    = { for n, c in local.shops : n => { size = c.kind == "servers" ? "big" : "small", server = aws_eks_cluster.all[n].endpoint, ca = aws_eks_cluster.all[n].certificate_authority[0].data, role = aws_iam_role.door[n].arn } }
    network  = aws_vpc.shop.id
    door     = aws_lb_target_group.web.arn
    registry = "${data.aws_caller_identity.me.account_id}.dkr.ecr.eu-north-1.amazonaws.com/shop/"
    database = { host = aws_db_instance.shop.address, password = random_password.database.result }
  }
}
