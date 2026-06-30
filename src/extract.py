import json
import urllib.request
import boto3
import os
from datetime import datetime

def lambda_handler(event, context):
    # API para obtener el precio de Bitcoin en USD
    url = "https://api.coindesk.com/v1/bpi/currentprice/BTC.json"
    
    try:
        # 1. SIMULAMOS EL FETCH A LA API PÚBLICA (Evitamos el URLError de Docker)
        # Comentamos la línea de urllib para que no intente salir a internet:
        # with urllib.request.urlopen(url) as response:
        #     data = json.loads(response.read().decode())
        
        # En su lugar, creamos un JSON fijo con la misma estructura que esperás:
        data = {
            "bpi": {
                "USD": {
                    "code": "USD",
                    "rate": "65,230.50",
                    "description": "United States Dollar",
                    "rate_float": 65230.5
                }
            },
            "chartName": "Bitcoin",
            "disclaimer": "Simulado localmente en LocalStack"
        }
        
        print("Datos de simulación generados con éxito (Modo Offline)")

        # 2. CONECTAMOS CON EL BUCKET DE AMAZON S3
        bucket_name = os.environ.get("BUCKET_NAME", "mi-bucket-crudo-local")
        
        # Truco para LocalStack: si detecta la variable AWS_ENDPOINT_URL de Localstack, la usa. 
        # Si no, inicia boto3 de forma normal para AWS real.
        endpoint_url = os.environ.get("AWS_ENDPOINT_URL")
        if endpoint_url:
            s3 = boto3.client('s3', endpoint_url=endpoint_url)
        else:
            s3 = boto3.client('s3')
        
        # 3. CREAMOS UN NOMBRE UNICO USANDO LA FECHA Y HORA
        # Resultado: datos_btc_20260629_231500.json
        timestamp = datetime.now().strftime("%Y%m%d_%H%M%S")
        file_name = f"datos_btc_{timestamp}.json"
        
        # 4. Guardamos el archivo JSON crudo en S3
        s3.put_object(
            Bucket=bucket_name,
            Key=file_name,
            Body=json.dumps(data),
            ContentType='application/json'
        )
        
        print(f"Archivo guardado exitosamente: {file_name}")
        
        return {
            'statusCode': 200,
            'body': json.dumps(f'¡Datos guardados con éxito en S3 como {file_name}!')
        }
        
    except Exception as e:
        print(f"Error en el pipeline: {str(e)}")
        raise e