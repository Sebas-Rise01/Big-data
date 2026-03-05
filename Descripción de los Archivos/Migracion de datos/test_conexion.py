import psycopg2

try:
    connection = psycopg2.connect(
        host="localhost",
        port="5432",
        database="bigdata",
        user="postgres",
        password="postgres"
    )

    cursor = connection.cursor()
    cursor.execute("SELECT version();")
    record = cursor.fetchone()

    print("✅ Conexión exitosa")
    print("Versión PostgreSQL:", record)

    cursor.close()
    connection.close()

except Exception as e:
    print("❌ Error de conexión:", e)