# The storehouse for our images: one shelf for every program
resource "aws_ecr_repository" "shelf" {
  for_each     = toset(["web", "products", "cart", "orders", "payment"])
  name         = "shop/${each.key}"
  force_delete = true
}

# GitHub may put images there. No password, only a ticket.
resource "aws_iam_openid_connect_provider" "github" {
  url            = "https://token.actions.githubusercontent.com"
  client_id_list = ["sts.amazonaws.com"]
}

variable "github_repo" {
  description = "Only this repository gets a ticket: name, and the same with the numbers of GitHub"
  type        = list(string)
}

resource "aws_iam_role" "github" {
  name = "fruit-shop-github"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Federated = aws_iam_openid_connect_provider.github.arn }
      Action    = "sts:AssumeRoleWithWebIdentity"
      Condition = { StringEquals = {
        "token.actions.githubusercontent.com:aud" = "sts.amazonaws.com"
        "token.actions.githubusercontent.com:sub" = [for r in var.github_repo : "repo:${r}:ref:refs/heads/main"]
      } }
    }]
  })
}

resource "aws_iam_role_policy" "github" {
  role = aws_iam_role.github.name
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      { Effect = "Allow", Resource = "*", Action = "ecr:GetAuthorizationToken" },
      { Effect = "Allow", Resource = values(aws_ecr_repository.shelf)[*].arn, Action = [
        "ecr:BatchCheckLayerAvailability", "ecr:BatchGetImage", "ecr:GetDownloadUrlForLayer",
        "ecr:InitiateLayerUpload", "ecr:UploadLayerPart", "ecr:CompleteLayerUpload", "ecr:PutImage",
      ] },
    ]
  })
}
