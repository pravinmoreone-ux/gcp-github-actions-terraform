# ==============================================================================
# Control E: Protected State and Data (SOC 2 CC6.1, ISO A.8.24, A.8.13)
# ==============================================================================
resource "google_storage_bucket" "tfstate" {
  name                        = "${var.project_id}-tfstate"
  location                    = var.region
  uniform_bucket_level_access = true
  public_access_prevention    = "enforced"

  versioning {
    enabled = true
  }

  lifecycle_rule {
    condition {
      num_newer_versions = 30
    }
    action {
      type = "Delete"
    }
  }
}

# ==============================================================================
# Control F: Immutable Audit Logging with 365-Day Retention (CC7.2, A.8.15)
# ==============================================================================
resource "google_project_iam_audit_config" "all_services" {
  project = var.project_id
  service = "allServices"

  audit_log_config {
    log_type = "ADMIN_READ"
  }
  audit_log_config {
    log_type = "DATA_READ"
  }
  audit_log_config {
    log_type = "DATA_WRITE"
  }
}

resource "google_storage_bucket" "audit_logs" {
  name                        = "${var.project_id}-audit-logs"
  location                    = var.region
  uniform_bucket_level_access = true
  public_access_prevention    = "enforced"

  retention_policy {
    retention_period = 31536000 # 365 days retention for SOC 2 Type II evidence
    is_locked        = false    # Set to true in production once verified
  }
}

resource "google_logging_project_sink" "audit_sink" {
  name                   = "audit-log-archive-sink"
  destination            = "storage.googleapis.com/${google_storage_bucket.audit_logs.name}"
  filter                 = "logName:\"cloudaudit.googleapis.com\""
  unique_writer_identity = true
}

resource "google_storage_bucket_iam_member" "sink_writer" {
  bucket = google_storage_bucket.audit_logs.name
  role   = "roles/storage.objectCreator"
  member = google_logging_project_sink.audit_sink.writer_identity
}

# ==============================================================================
# Control G: Automated Security Alerting (SOC 2 CC7.2, ISO A.8.16)
# ==============================================================================
resource "google_monitoring_notification_channel" "security_email" {
  count        = var.alert_email != "" ? 1 : 0
  display_name = "SecOps Alert Email"
  type         = "email"

  labels = {
    email_address = var.alert_email
  }
}

resource "google_monitoring_alert_policy" "iam_policy_changes" {
  display_name = "Security Alert - IAM Policy Modified"
  combiner     = "OR"

  conditions {
    display_name = "SetIamPolicy Audit Log Match"
    condition_matched_log {
      filter = "protoPayload.methodName=\"SetIamPolicy\""
    }
  }

  alert_strategy {
    notification_rate_limit {
      period = "300s"
    }
  }

  notification_channels = var.alert_email != "" ? [google_monitoring_notification_channel.security_email[0].id] : []
}

resource "google_monitoring_alert_policy" "firewall_changes" {
  display_name = "Security Alert - Firewall Rule Modified"
  combiner     = "OR"

  conditions {
    display_name = "VPC Firewall Change Audit Log Match"
    condition_matched_log {
      filter = "protoPayload.methodName=~\"compute\\\\.firewalls\\\\.(insert|patch|update|delete)\""
    }
  }

  alert_strategy {
    notification_rate_limit {
      period = "300s"
    }
  }

  notification_channels = var.alert_email != "" ? [google_monitoring_notification_channel.security_email[0].id] : []
}
