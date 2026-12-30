# One network for all clusters. So every pod can reach every other pod.
resource "aws_vpc" "shop" {
  cidr_block           = "10.0.0.0/16"
  enable_dns_hostnames = true
  tags                 = { Name = "fruit-shop" }
}

resource "aws_internet_gateway" "door" {
  vpc_id = aws_vpc.shop.id
}

# Two buildings (zones). In each of them a public and a private room.
resource "aws_subnet" "public" {
  for_each                = { a = 0, b = 1 }
  vpc_id                  = aws_vpc.shop.id
  availability_zone       = "eu-north-1${each.key}"
  cidr_block              = cidrsubnet("10.0.0.0/16", 3, each.value)
  map_public_ip_on_launch = true
  tags                    = { Name = "public-${each.key}", "kubernetes.io/role/elb" = "1" }
}

resource "aws_subnet" "private" {
  for_each          = { a = 2, b = 3 }
  vpc_id            = aws_vpc.shop.id
  availability_zone = "eu-north-1${each.key}"
  cidr_block        = cidrsubnet("10.0.0.0/16", 3, each.value)
  tags              = { Name = "private-${each.key}", "kubernetes.io/role/internal-elb" = "1" }
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.shop.id
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.door.id
  }
}

resource "aws_route_table_association" "public" {
  for_each       = aws_subnet.public
  subnet_id      = each.value.id
  route_table_id = aws_route_table.public.id
}

# Fargate pods live in the private rooms. Through this one-way door
# they can fetch their images, but nobody can come in.
resource "aws_eip" "nat" {
  domain = "vpc"
}

resource "aws_nat_gateway" "one_way" {
  allocation_id = aws_eip.nat.id
  subnet_id     = aws_subnet.public["a"].id
  depends_on    = [aws_internet_gateway.door]
}

resource "aws_route_table" "private" {
  vpc_id = aws_vpc.shop.id
  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.one_way.id
  }
}

resource "aws_route_table_association" "private" {
  for_each       = aws_subnet.private
  subnet_id      = each.value.id
  route_table_id = aws_route_table.private.id
}
