# Plan-only test for the flow log bucket expiration.
# Uses mock_provider so no AWS credentials are required.

mock_provider "aws" {
  mock_data "aws_iam_policy_document" {
    defaults = {
      json = "{\"Version\":\"2012-10-17\",\"Statement\":[]}"
    }
  }

  mock_resource "aws_s3_bucket" {
    defaults = {
      arn = "arn:aws:s3:::test-vpc-flow-log"
    }
  }
}

variables {
  cluster_name          = "test"
  aws_account_id        = "123456789012"
  aws_region            = "us-east-1"
  azs                   = ["us-east-1a", "us-east-1b", "us-east-1c"]
  vpc_cidr              = "10.0.0.0/16"
  private_subnets_cidrs = ["10.0.0.0/20"]
  public_subnets_cidrs  = ["10.0.128.0/20"]
  flow_logs_enable      = true
}

run "no_expiration_by_default" {
  command = plan

  assert {
    condition     = module.vpc_flow_logs_bucket[0].s3_bucket_lifecycle_configuration_rules == ""
    error_message = "flow log bucket must keep objects forever when flow_logs_bucket_expiration_days is null"
  }
}

run "expiration_set" {
  command = plan

  variables {
    flow_logs_bucket_expiration_days = 180
  }

  assert {
    condition     = one(module.vpc_flow_logs_bucket[0].s3_bucket_lifecycle_configuration_rules).expiration[0].days == 180
    error_message = "flow log bucket lifecycle rule must expire objects after flow_logs_bucket_expiration_days"
  }
}

run "expiration_must_be_positive" {
  command = plan

  variables {
    flow_logs_bucket_expiration_days = 0
  }

  expect_failures = [var.flow_logs_bucket_expiration_days]
}
