resource "aws_cloudwatch_dashboard" "main" {
  dashboard_name = "CloudWatch-Demo-Dashboard"

  dashboard_body = jsonencode({
    widgets = [
      {
        type   = "metric"
        x      = 0
        y      = 0
        width  = 12
        height = 6
        properties = {
          metrics = [
            ["AWS/EC2", "CPUUtilization", "InstanceId", aws_instance.app.id]
          ]
          period = 300
          stat   = "Average"
          region = var.region
          title  = "EC2 CPU Utilization"
        }
      },
      {
        type   = "metric"
        x      = 0
        y      = 6
        width  = 12
        height = 6
        properties = {
          metrics = [
            ["CWAgent", "mem_used_percent", "InstanceId", aws_instance.app.id, "InstanceType", "t3.micro"]
          ]
          period = 60
          stat   = "Average"
          region = var.region
          title  = "Memory Usage (%)"
        }
      },
      {
        type   = "metric"
        x      = 12
        y      = 0
        width  = 12
        height = 6
        properties = {
          metrics = [
            ["CWAgent", "disk_used_percent", "InstanceId", aws_instance.app.id, "InstanceType", "t3.micro", "path", "/", "device", "nvme0n1p1", "fstype", "xfs"]
            # Note: Device/Fstype might vary based on AMI. 
            # Generic approach might fail to graph if dimensions don't match exactly.
            # Simplified view without extra dimensions usually works if agent configuration matches.
            # However, CWAgent often requires all dimensions. 
            # For simplicity in this demo, I try to match what standard AL2023 defaults might be, 
            # Or I can use a query if I knew how to wildcard in dashboard easily, but strictly defined metrics are safer.
            # Let's try minimal dimensions first which might match better:
            # ["CWAgent", "disk_used_percent", "InstanceId", aws_instance.app.id, "path", "/"]
          ]
          period = 60
          stat   = "Average"
          region = var.region
          title  = "Disk Usage (%)"
        }
      }
    ]
  })
}

resource "aws_cloudwatch_metric_alarm" "cpu_high" {
  alarm_name          = "cpu-utilization-high"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = "1"
  metric_name         = "CPUUtilization"
  namespace           = "AWS/EC2"
  period              = "60"
  statistic           = "Average"
  threshold           = "70"
  alarm_description   = "This metric monitors ec2 cpu utilization"
  actions_enabled     = true

  alarm_actions = [aws_sns_topic.alarm_topic.arn]
  ok_actions    = [aws_sns_topic.alarm_topic.arn]

  dimensions = {
    InstanceId = aws_instance.app.id
  }
}
