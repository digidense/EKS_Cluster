########################################################
# LOCALS
########################################################
locals {
  # 1. Map your custom subnets
  public_subnet_ids  = [aws_subnet.Pub_sub1.id, aws_subnet.pub_sub2.id]
  private_subnet_ids = [aws_subnet.priv_sub1.id, aws_subnet.priv_sub2.id]

  # 2. ADD THIS LINE: This fixes the "undeclared local value" error in min.tf
  # It creates a single list of all subnets for your minimal instance to use.
  subnet_ids = concat(local.public_subnet_ids, local.private_subnet_ids)

  # 3. EKS Specific Logic
  control_plane_subnet_ids = var.control_plane_public ? local.public_subnet_ids : local.private_subnet_ids
  node_subnet_ids          = local.private_subnet_ids

  # 4. Security Groups
  security_group_ids = length(var.security_group_ids) > 0 ? var.security_group_ids : [aws_vpc.my_eks_vpc.default_security_group_id]
}

########################################################
# EKS CLUSTER
########################################################
resource "aws_eks_cluster" "main" {
  name     = var.cluster_name
  role_arn = aws_iam_role.eks_cluster_role.arn

  vpc_config {
    subnet_ids         = local.control_plane_subnet_ids
    security_group_ids = local.security_group_ids

    # CRITICAL: Enable private access so nodes in private subnets 
    # can reach the API server without going over the internet.
    endpoint_private_access = true
    endpoint_public_access  = var.control_plane_public
    public_access_cidrs     = var.control_plane_public ? ["0.0.0.0/0"] : []
  }

  depends_on = [aws_iam_role_policy_attachment.eks_cluster_policies]
  tags       = merge(var.tags, { Name = var.cluster_name })
}

########################################################
# EKS NODE GROUP
########################################################
resource "aws_launch_template" "node" {
  name_prefix   = "eks-node-lt-"
  instance_type = var.ec2_instance_type

  network_interfaces {
    device_index                = 0
    associate_public_ip_address = false # Strict private IPs for nodes
    delete_on_termination       = true
    security_groups             = local.security_group_ids
  }

  tag_specifications {
    resource_type = "instance"
    tags          = merge(var.tags, { Name = var.node_group_name })
  }
}

resource "aws_eks_node_group" "default" {
  cluster_name    = aws_eks_cluster.main.name
  node_group_name = var.node_group_name
  node_role_arn   = aws_iam_role.eks_node_role.arn
  subnet_ids      = local.node_subnet_ids # Deploying to Private Subnets

  launch_template {
    id      = aws_launch_template.node.id
    version = aws_launch_template.node.latest_version
  }

  scaling_config {
    desired_size = var.desired_size
    max_size     = var.max_size
    min_size     = var.min_size
  }

  # Ensure NAT Gateway is ready so nodes can download bootstrap scripts
  depends_on = [
    aws_iam_role_policy_attachment.eks_node_policies,
    aws_nat_gateway.nat_gw
  ]

  tags = merge(var.tags, { Name = var.node_group_name })
}