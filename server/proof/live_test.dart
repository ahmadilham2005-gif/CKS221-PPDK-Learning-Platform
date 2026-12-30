import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:ppdk_learning/core/auth/api.dart';
void main(){
  test('Real sign in and rejected credentials on loopback',() async {
    for(final pair in {'child1':'SUN_PIN','teacher1':'TEACHER_PASSWORD','admin1':'ADMIN_PASSWORD'}.entries){
      final session=await login(pair.key,Platform.environment[pair.value]!);
      expect(session.userId,pair.key);
      expect(session.role,pair.key.replaceAll('1',''));
      expect(session.token.isNotEmpty,true);
    }
    await expectLater(login('child1','incorrect'), throwsFormatException);
  });
}
