import 'package:postgres/postgres.dart';

class DatabaseService {
  static Future<Connection> getConnection() async {
    return await Connection.open(
      Endpoint(
        host: 'gctsatelital.com',
        database: 'app_core',
        username: 'flutter',
        password: '5cxkdu6lo',
        port: 5432,
      ),
      settings: const ConnectionSettings(
        sslMode: SslMode.disable,
        connectTimeout: Duration(seconds: 15),
      ),
    );
  }
}