# =============================================================================
# 1. EMPAQUETAR SCRIPTS DE PYTHON (.zip)
# =============================================================================

# Lambda 1: Extracción
data "archive_file" "lambda_zip" {
  type        = "zip"
  source_file = "src/extract.py"
  output_path = "extract.zip"
}

# Lambda 2: Procesamiento
data "archive_file" "process_lambda_zip" {
  type        = "zip"
  source_file = "src/process.py"
  output_path = "process.zip"
}

# =============================================================================
# 2. ROL DE IAM (Ficticio para LocalStack)
# =============================================================================
resource "aws_iam_role" "lambda_role" {
  name = "pipeline_lambda_role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "lambda.amazonaws.com"
        }
      }
    ]
  })
}

# =============================================================================
# 3. ALMACENAMIENTO (Amazon S3)
# =============================================================================
resource "aws_s3_bucket" "bucket_crudo" {
  bucket        = "mi-bucket-crudo-local"
  force_destroy = true
}

# =============================================================================
# 4. BASE DE DATOS (Amazon DynamoDB)
# =============================================================================
resource "aws_dynamodb_table" "tabla_procesada" {
  name         = "DatosProcesadosFinancieros"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "id"

  attribute {
    name = "id"
    type = "S"
  }
}

# =============================================================================
# 5. NOTIFICACIONES Y ALERTAS (Amazon SNS)
# =============================================================================
resource "aws_sns_topic" "alertas_pipeline" {
  name = "alertas-pipeline-data"
}

resource "aws_sns_topic_subscription" "email_subscription" {
  topic_arn = aws_sns_topic.alertas_pipeline.arn
  protocol  = "email"
  endpoint  = "tu-email@ejemplo.com" # <-- Cambialo por tu correo real
}

# ==============================================================================
# # 6. FUNCIÓN LAMBDA 1: EXTRACCIÓN DE DATOS
# ==============================================================================
resource "aws_lambda_function" "lambda_extract" {
  filename         = "extract.zip"
  function_name    = "pipeline_extract_data"
  role             = aws_iam_role.lambda_role.arn
  handler          = "extract.lambda_handler"
  runtime          = "python3.10"
  timeout          = 30
  source_code_hash = data.archive_file.lambda_zip.output_base64sha256

  environment {
    variables = {
      BUCKET_NAME         = aws_s3_bucket.bucket_crudo.id
      AWS_ENDPOINT_URL = "http://host.docker.internal:4566"
      LOCALSTACK_HOSTNAME = "localhost"
    }
  }
}

# =============================================================================
# 7. AUTOMATIZACIÓN DE EXTRACCIÓN (EventBridge / Trigger Temporal)
# =============================================================================
resource "aws_cloudwatch_event_rule" "extract_trigger_rule" {
  name                = "pipeline_extract_schedule"
  description         = "Dispara la lambda de extraccion de forma automatica cada 5 minutos"
  schedule_expression = "rate(5 minutes)"
}

resource "aws_cloudwatch_event_target" "extract_trigger_target" {
  rule      = aws_cloudwatch_event_rule.extract_trigger_rule.name
  target_id = "TargetLambdaExtract"
  arn       = aws_lambda_function.lambda_extract.arn
}

resource "aws_lambda_permission" "allow_eventbridge_to_extract" {
  statement_id  = "AllowExecutionFromCloudWatch"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.lambda_extract.function_name
  principal     = "events.amazonaws.com"
  source_arn    = aws_cloudwatch_event_rule.extract_trigger_rule.arn
}

# =============================================================================
# 8. FUNCIÓN LAMBDA 2: PROCESAMIENTO Y ALERTAS
# =============================================================================
resource "aws_lambda_function" "lambda_process" {
  filename         = "process.zip"
  function_name    = "pipeline_process_data"
  role             = aws_iam_role.lambda_role.arn
  handler          = "process.lambda_handler"
  runtime          = "python3.10"
  source_code_hash = data.archive_file.process_lambda_zip.output_base64sha256

  environment {
    variables = {
      DYNAMODB_TABLE = aws_dynamodb_table.tabla_procesada.name
      SNS_TOPIC_ARN  = aws_sns_topic.alertas_pipeline.arn
    }
  }
}

# =============================================================================
# 9. DISPARADOR DE S3 (S3 Event Notification -> Lambda Process)
# =============================================================================
resource "aws_lambda_permission" "allow_s3_to_process" {
  statement_id  = "AllowExecutionFromS3Bucket"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.lambda_process.function_name
  principal     = "s3.amazonaws.com"
  source_arn    = aws_s3_bucket.bucket_crudo.arn
}

resource "aws_s3_bucket_notification" "s3_trigger" {
  bucket = aws_s3_bucket.bucket_crudo.id

  lambda_function {
    lambda_function_arn = aws_lambda_function.lambda_process.arn
    events              = ["s3:ObjectCreated:*"]
  }

  depends_on = [aws_lambda_permission.allow_s3_to_process]
}