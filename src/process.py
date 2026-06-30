import json

def lambda_handler(event, context):
    # LocalStack va a ejecutar esto cuando caiga un archivo a S3
    print("--- ¡Segunda Lambda Activada por S3! ---")
    
    try:
        # Procesar el registro del evento de S3
        for record in event.get('Records', []):
            bucket = record['s3']['bucket']['name']
            key = record['s3']['object']['key']
            print(f"Procesando archivo: {key} desde el bucket: {bucket}")
            
        # Aquí irá tu lógica para limpiar datos y guardar en DynamoDB o alertar por SNS
        
        return {
            'statusCode': 200,
            'body': json.dumps('Procesamiento completado con éxito en LocalStack')
        }
    except Exception as e:
        print(f"Error procesando el evento: {str(e)}")
        return {
            'statusCode': 500,
            'body': json.dumps(f'Error: {str(e)}')
        }