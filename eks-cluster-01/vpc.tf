resource "aws_vpc" "my_eks_vpc" {
  cidr_block = "10.0.0.0/16"
  tags = {
    Name = "${var.cluster_name}-vpc"
  }
}

resource "aws_subnet" "Pub_sub1" {
  vpc_id                  = aws_vpc.my_eks_vpc.id
  cidr_block              = "10.0.1.0/24"
  availability_zone       = "us-east-1a"
  map_public_ip_on_launch = true
}

resource "aws_subnet" "pub_sub2" {
  vpc_id                  = aws_vpc.my_eks_vpc.id
  cidr_block              = "10.0.2.0/24"
  availability_zone       = "us-east-1b"
  map_public_ip_on_launch = true
}

resource "aws_subnet" "priv_sub1" {
  vpc_id            = aws_vpc.my_eks_vpc.id
  cidr_block        = "10.0.3.0/24"
  availability_zone = "us-east-1a"
}
resource "aws_subnet" "priv_sub2" {
  vpc_id            = aws_vpc.my_eks_vpc.id
  cidr_block        = "10.0.4.0/24"
  availability_zone = "us-east-1b"
}

resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.my_eks_vpc.id
  tags = {
    Name = "${var.cluster_name}-igw"
  }
}
resource "aws_route_table" "public_rt" {
  vpc_id = aws_vpc.my_eks_vpc.id
  tags = {
    Name = "${var.cluster_name}-public-rt"
  }
}
resource "aws_route" "public_rt_route" {
  route_table_id         = aws_route_table.public_rt.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.igw.id
}

resource "aws_route_table_association" "pub_sub1_assoc" {
  subnet_id      = aws_subnet.Pub_sub1.id
  route_table_id = aws_route_table.public_rt.id
}

resource "aws_route_table_association" "pub_sub2_assoc" {
  subnet_id      = aws_subnet.pub_sub2.id
  route_table_id = aws_route_table.public_rt.id
}

resource "aws_nat_gateway" "nat_gw" {
  allocation_id = aws_eip.nat_eip.id
  subnet_id     = aws_subnet.Pub_sub1.id
  tags = {
    Name = "${var.cluster_name}-nat-gw"
  }
}

resource "aws_eip" "nat_eip" {
  tags = {
    Name = "${var.cluster_name}-nat-eip"
  }
}

resource "aws_route_table" "private_rt" {
  vpc_id = aws_vpc.my_eks_vpc.id
  tags = {
    Name = "${var.cluster_name}-private-rt"
  }
}

resource "aws_route" "private_rt_route" {
  route_table_id         = aws_route_table.private_rt.id
  destination_cidr_block = "0.0.0.0/0"
  nat_gateway_id         = aws_nat_gateway.nat_gw.id
}
resource "aws_route_table_association" "priv_sub1_assoc" {
  subnet_id      = aws_subnet.priv_sub1.id
  route_table_id = aws_route_table.private_rt.id
}
resource "aws_route_table_association" "priv_sub2_assoc" {
  subnet_id      = aws_subnet.priv_sub2.id
  route_table_id = aws_route_table.private_rt.id
}
########################################################