# Pipeline de Ingesta y Procesamiento de Datos Automatizado (Serverless + IaC)

Este proyecto despliega un sistema automatizado de recolección y procesamiento de datos simulando un entorno de nube 100% real a través de código. La infraestructura completa está orquestada con **Terraform** y se ejecuta de manera local utilizando **LocalStack** y **Docker Desktop**, evitando costos de proveedores de nube durante la etapa de desarrollo.

## 🛠️ Arquitectura del Sistema
* **Gatillo Temporal (AWS EventBridge):** Una regla cronometrada activa la función Lambda de extracción de manera automática cada 5 minutos.
* **Extracción (AWS Lambda & Python):** La función empaquetada realiza la ingesta simulada de datos JSON y los deposita en el almacenamiento crudo.
* **Almacenamiento Crudo (Amazon S3):** Un bucket local (`mi-bucket-crudo-local`) recibe y almacena los archivos temporales de forma organizada por marcas de tiempo.
* **Procesamiento y Notificación (AWS Lambda, DynamoDB & SNS):** Un trigger basado en eventos de S3 despierta automáticamente a la segunda función Lambda para el procesamiento analítico y la posterior activación de alertas.

## 🚀 Despliegue Local vs. Producción
* **Entorno Local (Docker):** Para saltear de forma limpia las restricciones de red y el aislamiento de los contenedores de Docker de las funciones Lambda sin requerir configuraciones de red complejas, la variable de entorno `AWS_ENDPOINT_URL` está configurada apuntando a `http://host.docker.internal:4566`. Esto permite una comunicación directa y veloz hacia LocalStack.
* **Paso a Producción (AWS Real):** El código es nativo para Cloud. Al migrar a una cuenta de AWS real, solo se requiere modificar el endpoint por defecto en Terraform y descomentar la integración directa con la API REST externa en los scripts de Python.

## 💻 Comandos Útiles para el Laboratorio

### Levantar el entorno virtualizado:
docker-compose up -d
### Desplegar y actualizar la infraestructura con IaC:
terraform init
terraform apply -auto-approve
### Invocar manualmente la Lambda de ingesta:
docker exec -it localstack_aws awslocal lambda invoke --function-name pipeline_extract_data /dev/stdout
### Verificar los objetos dentro del Bucket de S3:
docker exec -it localstack_aws awslocal s3 ls s3://mi-bucket-crudo-local --recursive
