
# Application Auto Scaling Group
resource "aws_autoscaling_group" "app" {
  name             = "${var.project_name}-${var.environment}-ASG"
  min_size         = 2
  desired_capacity = 2
  max_size         = 4

  vpc_zone_identifier = [
    aws_subnet.app_private_az1.id,
    aws_subnet.app_private_az2.id
  ]

  target_group_arns = [
    aws_lb_target_group.app.arn
  ]

  health_check_type         = "ELB"
  health_check_grace_period = 300

  launch_template {
    id      = aws_launch_template.app.id
    version = "$Latest"
  }

  tag {
    key                 = "Name"
    value               = "${var.project_name}-App-Server"
    propagate_at_launch = true
  }

  tag {
    key                 = "Environment"
    value               = var.environment
    propagate_at_launch = true
  }

  tag {
    key                 = "Project"
    value               = var.project_name
    propagate_at_launch = true
  }

  depends_on = [
    aws_db_instance.main,
    aws_ssm_parameter.db_password,
    aws_iam_role_policy.db_parameter_access,
    aws_iam_role_policy_attachment.ssm_managed_instance_core
  ]
}

# Auto Scaling Policy - CPU Target Tracking
resource "aws_autoscaling_policy" "cpu_target_tracking" {
  name                   = "Baraluxe-CPU-Target-Tracking"
  policy_type            = "TargetTrackingScaling"
  autoscaling_group_name = aws_autoscaling_group.app.name

  estimated_instance_warmup = 300

  target_tracking_configuration {
    predefined_metric_specification {
      predefined_metric_type = "ASGAverageCPUUtilization"
    }

    target_value = 60.0
  }
}
