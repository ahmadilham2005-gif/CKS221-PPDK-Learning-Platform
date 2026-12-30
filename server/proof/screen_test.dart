import 'dart:io';
import 'package:flutter/services.dart';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ppdk_learning/main.dart';
import 'package:ppdk_learning/core/auth/api.dart';
void main(){
 testWidgets('Sun signs in through the real API and reaches the activity menu',(t)async{
  t.view.physicalSize=const Size(1280,800);
  t.view.devicePixelRatio=1;
  final key=GlobalKey();
  await t.runAsync(()async{
   final base=Platform.environment['FLUTTER_ROOT']!+'/bin/cache/artifacts/material_fonts/';
   for(final font in {'Roboto':['roboto-regular.ttf','roboto-bold.ttf'],'MaterialIcons':['materialicons-regular.otf']}.entries){
    final loader=FontLoader(font.key);
    for(final f in font.value){loader.addFont(File(base+f).readAsBytes().then((b)=>ByteData.sublistView(b)));}
    await loader.load();
   }
  });
  final original=HttpOverrides.current;
  HttpOverrides.global=null;
  addTearDown((){HttpOverrides.global=original;t.view.resetPhysicalSize();t.view.resetDevicePixelRatio();});
  bool signed=false; Future<Session>? request;
  await t.pumpWidget(RepaintBoundary(key:key,child:MaterialApp(theme:ThemeData(fontFamily:'Roboto',colorSchemeSeed:const Color(0xff005757),scaffoldBackgroundColor:const Color(0xfff2faf7)),debugShowCheckedModeBanner:false,home:SessionGate(authenticate:(u,p)async{
    expect(u,'child1'); expect(p==Platform.environment['SUN_PIN'],true); final session=await request!;
    signed=session?.role=='child' && session?.userId=='child1';
    return session;
  }))));
  await t.tap(find.text('Sun'));await t.pumpAndSettle();
  await t.enterText(find.byType(TextField).last,Platform.environment['SUN_PIN']!);
  await t.runAsync(()async{request=login('child1',Platform.environment['SUN_PIN']!);await request;});await t.tap(find.text('Sign in'));
  for(int i=0;!signed && i<100;i++){await t.runAsync(()=>Future<void>.delayed(const Duration(milliseconds:80)));await t.pump(const Duration(milliseconds:80));}
  await t.pumpAndSettle();
  expect(signed,true);
  expect(find.text('Choose an activity'),findsOneWidget);
  final boundary=key.currentContext!.findRenderObject() as RenderRepaintBoundary;
  await t.runAsync(()async{
    final image=await boundary.toImage();
    final bytes=await image.toByteData(format:ui.ImageByteFormat.png);
    await File('../activity.png').writeAsBytes(bytes!.buffer.asUint8List());
  });
 });
}
