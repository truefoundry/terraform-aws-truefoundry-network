locals {
  vpc_name = "${var.cluster_name}-vpc"

  # No bucket of our own when the flow logs go to an existing one (flow_logs_destination_arn).
  flow_logs_create_bucket = var.flow_logs_enable && var.flow_logs_destination_arn == null

  flow_logs_bucket_arn = local.flow_logs_create_bucket ? module.vpc_flow_logs_bucket[0].s3_bucket_arn : null

  default_tags = {
    "truefoundry-terraform-module" = "network"
    "truefoundry-managed"          = "true"
    "truefoundry-cluster-name"     = var.cluster_name
    "cluster-name"                 = var.cluster_name
  }

  tags = merge(var.disable_default_tags ? {} : local.default_tags, var.tags)
  required_private_tags = {
    "kubernetes.io/cluster/${var.cluster_name}" = "shared"
    "subnet"                                    = "private"
    "kubernetes.io/role/internal-elb"           = "1"
  }
  required_public_tags = {
    "kubernetes.io/cluster/${var.cluster_name}" = "shared"
    "subnet"                                    = "public"
    "kubernetes.io/role/elb"                    = "1"
  }

  private_subnets_missing_tags = var.shim ? [
    for i, s in data.aws_subnet.private_subnets : {
      id      = s.id
      missing = [for k, v in local.required_private_tags : k if lookup(s.tags, k, null) != v]
    } if length([for k, v in local.required_private_tags : k if lookup(s.tags, k, null) != v]) > 0
  ] : []

  public_subnets_missing_tags = var.shim ? [
    for i, s in data.aws_subnet.public_subnets : {
      id      = s.id
      missing = [for k, v in local.required_public_tags : k if lookup(s.tags, k, null) != v]
    } if length([for k, v in local.required_public_tags : k if lookup(s.tags, k, null) != v]) > 0
  ] : []


}
