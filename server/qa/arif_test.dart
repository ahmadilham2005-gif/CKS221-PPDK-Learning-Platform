import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:http/http.dart' as http;
import 'package:ppdk_learning/core/auth/api.dart';
import 'package:ppdk_learning/shared/tablet_progress.dart';
import 'package:sqflite/sqflite.dart';
import 'dart:convert';
void main(){
 IntegrationTestWidgetsFlutterBinding.ensureInitialized();
 testWidgets('Real PostgreSQL outage and SQLite recovery',(t)async{
   final setup=await http.get(Uri.parse('$apiBase/qa-once'));
   expect(setup.statusCode,200);
   final session=await login('child1',setup.body);
   final q=TabletProgress(apiBase,session.userId,session.token);
   addTearDown(q.dispose);
   expect(await q.record('literacy',2,1250),10);
   expect(await q.record('living',4,2700),isNull);
   final db=await openDatabase('ppdk_integration.db');
   final scope=jsonEncode([apiBase,session.userId]);
   Future<int> rows()async=>(await db.query('attempts',where:'owner=?',whereArgs:[scope])).length;
   expect(await rows(),1);
   expect(q.status.value.pending,1);
   print('ANDROID SQLite pending=1');
   for(int i=0;i<100 && q.status.value.pending>0;i++){await t.pump(const Duration(milliseconds:500));}
   expect(q.status.value.confirmed,20);
   expect(q.status.value.pending,0);
   expect(await rows(),0);
   print('ANDROID SQLite pending=0 confirmed=20');
 });
}
