import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:sembast/sembast_io.dart';

import 'app_repository.dart';

Future<AppRepository> openLocalRepository() async {
  final directory = await getApplicationSupportDirectory();
  await directory.create(recursive: true);
  final file = path.join(directory.path, 'stolfapp.db');
  return SembastRepository(await databaseFactoryIo.openDatabase(file));
}
