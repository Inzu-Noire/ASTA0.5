import 'dart:convert';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:android_intent_plus/android_intent.dart';
import 'package:intl/intl.dart';
import 'package:speech_to_text/speech_to_text.dart';

void main() async { WidgetsFlutterBinding.ensureInitialized(); runApp(const AstaApp()); }
const bg=Color(0xFF080B19), panel=Color(0xB51B2340), accent=Color(0xFF9B8CFF);
class AstaApp extends StatelessWidget {
 const AstaApp({super.key});
 @override Widget build(BuildContext c)=>MaterialApp(title:'ASTA',debugShowCheckedModeBanner:false,
 theme:ThemeData(brightness:Brightness.dark,scaffoldBackgroundColor:bg,colorScheme:ColorScheme.fromSeed(seedColor:accent,brightness:Brightness.dark),useMaterial3:true),home:const Home());
}
class Line {
 String text; bool mine; DateTime time;
 Line(this.text,this.mine,this.time);
 Map<String,dynamic> json()=>{'text':text,'mine':mine,'time':time.toIso8601String()};
 factory Line.from(Map<String,dynamic> j)=>Line(j['text']??'',j['mine']??false,DateTime.tryParse(j['time']??'')??DateTime.now());
}
class Task {
 String title,priority; bool done; DateTime? due; int id;
 Task(this.title,this.priority,this.done,{this.due,this.id=0});
 Map<String,dynamic> json()=>{'title':title,'priority':priority,'done':done,'due':due?.toIso8601String(),'id':id};
 factory Task.from(Map<String,dynamic> j)=>Task(j['title']??'',j['priority']??'Normal',j['done']??false,due:DateTime.tryParse(j['due']??''),id:j['id']??0);
}
class Home extends StatefulWidget {const Home({super.key});@override State<Home> createState()=>_HomeState();}
class _HomeState extends State<Home> {
 int tab=0,nextId=100; bool loading=true,speak=true,noticeOk=false,speechReady=false,listening=false,voiceMode=false,voiceBusy=false;
 String bot='ASTA',title='Master',custom='',voiceKey='';
 double rate=.43,pitch=.82;
 List<Line> chat=[];List<Task> tasks=[];List<String> notes=[];List<Map<String,String>> voices=[];
 final msg=TextEditingController(),taskBox=TextEditingController(),noteBox=TextEditingController(),scroll=ScrollController();
 final tts=FlutterTts(),notices=FlutterLocalNotificationsPlugin();
 final speech=SpeechToText();
 String get who=>title=='Custom'?(custom.isEmpty?'there':custom):title;
 @override void initState(){super.initState();start();}
 Future<void> start() async {await load();await initNotifications();await initVoice();await initSpeech();}
 Future<void> load() async {
  final p=await SharedPreferences.getInstance();
  List<dynamic> read(String k){try{return jsonDecode(p.getString(k)??'[]') as List;}catch(_){return [];}}
  bot=p.getString('bot')??'ASTA';title=p.getString('title')??'Master';custom=p.getString('custom')??'';
  speak=p.getBool('speak')??true;voiceKey=p.getString('voice')??'';rate=p.getDouble('rate')??.43;pitch=p.getDouble('pitch')??.82;nextId=p.getInt('nextId')??100;
  chat=read('chat').map((e)=>Line.from(Map<String,dynamic>.from(e))).toList();
  tasks=read('tasks').map((e)=>Task.from(Map<String,dynamic>.from(e))).toList();notes=p.getStringList('notes')??[];
  if(chat.isEmpty)chat.add(Line('Good day, '+who+'. I am '+bot+'. How may I assist?',false,DateTime.now()));
  if(mounted)setState(()=>loading=false);await saveChat();
 }
 Future<void> saveChat()async{final p=await SharedPreferences.getInstance();await p.setString('chat',jsonEncode(chat.map((e)=>e.json()).toList()));}
 Future<void> saveTasks()async{final p=await SharedPreferences.getInstance();await p.setString('tasks',jsonEncode(tasks.map((e)=>e.json()).toList()));await p.setInt('nextId',nextId);}
 Future<void> saveNotes()async{final p=await SharedPreferences.getInstance();await p.setStringList('notes',notes);}
 Future<void> savePrefs()async{final p=await SharedPreferences.getInstance();await p.setString('bot',bot);await p.setString('title',title);await p.setString('custom',custom);await p.setBool('speak',speak);await p.setString('voice',voiceKey);await p.setDouble('rate',rate);await p.setDouble('pitch',pitch);}
 Future<void> initNotifications()async{
  tzdata.initializeTimeZones();
  try{final z=await FlutterTimezone.getLocalTimezone();tz.setLocalLocation(tz.getLocation(z));}catch(_){}
  await notices.initialize(const InitializationSettings(android:AndroidInitializationSettings('@mipmap/ic_launcher')));
  final a=notices.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
  final ok=await a?.requestNotificationsPermission();if(mounted)setState(()=>noticeOk=ok??true);
 }
 Future<void> initSpeech()async{
  try{final ok=await speech.initialize(onStatus:(s){if(mounted)setState(()=>listening=s=='listening');},onError:(_){if(mounted)setState(()=>listening=false);});
   if(mounted)setState(()=>speechReady=ok);
  }catch(_){if(mounted)setState(()=>speechReady=false);}
 }
 Future<void> startVoiceMode()async{if(voiceMode)return;if(!speechReady)await initSpeech();if(!speechReady){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Speech recognition unavailable.')));return;}setState(()=>voiceMode=true);await listenVoiceTurn();}
 Future<void> stopVoiceMode()async{voiceMode=false;voiceBusy=false;await speech.stop();if(mounted)setState(()=>listening=false);}
 Future<void> listenVoiceTurn()async{if(!voiceMode||!mounted||voiceBusy||listening)return;try{await speech.listen(listenFor:const Duration(seconds:40),pauseFor:const Duration(seconds:3),onResult:(r){if(r.finalResult&&r.recognizedWords.trim().isNotEmpty)voiceTurn(r.recognizedWords.trim());});if(mounted)setState(()=>listening=true);}catch(_){if(mounted)setState(()=>listening=false);}}
 Future<void> voiceTurn(String words)async{if(voiceBusy||!voiceMode)return;voiceBusy=true;await speech.stop();if(!mounted){voiceBusy=false;return;}setState(()=>listening=false);msg.text=words;await send();voiceBusy=false;if(voiceMode&&mounted){await Future.delayed(const Duration(milliseconds:250));await listenVoiceTurn();}}
 Future<void> toggleListening()async{
  if(!speechReady){await initSpeech();if(!speechReady){if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Speech recognition is not available on this phone. You can still type to ASTA.')));return;}}
  if(listening){await speech.stop();if(mounted)setState(()=>listening=false);return;}
  try{await speech.listen(onResult:(result){if(mounted)setState(()=>msg.text=result.recognizedWords);},listenFor:const Duration(seconds:30),pauseFor:const Duration(seconds:3));if(mounted)setState(()=>listening=true);}
  catch(_){if(mounted){setState(()=>listening=false);ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Could not start the microphone. Check microphone permission.')));}}
 }
 Future<void> initVoice()async{
  await tts.setLanguage('en-GB');await tts.awaitSpeakCompletion(true);await tts.setSpeechRate(rate);await tts.setPitch(pitch);
  try{final raw=await tts.getVoices;final found=<Map<String,String>>[];
   if(raw is List)for(final x in raw){if(x is Map){final n=''+(x['name']??''),l=''+(x['locale']??'');if(n.isNotEmpty&&l.toLowerCase().startsWith('en'))found.add({'name':n,'locale':l});}}
   found.sort((a,b)=>a['name']!.compareTo(b['name']!));if(mounted)setState(()=>voices=found);
   for(final v in voices){if((v['name']??'')+'|'+(v['locale']??'')==voiceKey){await tts.setVoice(v);break;}}
  }catch(_){}
 }
 Future<void> say(String s)async{if(speak){try{await tts.setSpeechRate(rate);await tts.setPitch(pitch);await tts.speak(s);}catch(_){}}}
 DateTime? dueFrom(String s){
  final q=s.toLowerCase(),n=DateTime.now();DateTime? d;
  if(q.contains('tomorrow'))d=DateTime(n.year,n.month,n.day+1);else if(q.contains('today'))d=DateTime(n.year,n.month,n.day);
  else{final m=RegExp(r'\b(\d{1,2})/(\d{1,2})\b').firstMatch(q);if(m!=null)d=DateTime(n.year,int.parse(m.group(2)!),int.parse(m.group(1)!));}
  if(d==null)return null;var h=9,mi=0;
  final t=RegExp(r'\b(\d{1,2})(?::(\d{2}))?\s*(am|pm)\b').firstMatch(q),m=RegExp(r'\b([01]?\d|2[0-3]):([0-5]\d)\b').firstMatch(q);
  if(t!=null){h=int.parse(t.group(1)!);mi=int.tryParse(t.group(2)??'0')??0;if(t.group(3)=='pm'&&h<12)h+=12;if(t.group(3)=='am'&&h==12)h=0;}else if(m!=null){h=int.parse(m.group(1)!);mi=int.parse(m.group(2)!);}else return null;
  final result=DateTime(d.year,d.month,d.day,h,mi);return result.isAfter(n)?result:null;
 }
 String clean(String s)=>s.replaceFirst(RegExp(r'^(asta[, ]*)?',caseSensitive:false),'').replaceFirst(RegExp(r'^(please\s+)?(remind me to|create me a task|make me a task|add me a task|add task|add a task|create task|create a task|task:)\s*',caseSensitive:false),'').replaceAll(RegExp(r'\b(high|medium|low)\s*(priority)?\b',caseSensitive:false),'').replaceAll(RegExp(r'\b(today|tomorrow|at\s+\d{1,2}(:\d{2})?\s*(am|pm)?)\b',caseSensitive:false),'').trim().replaceAll(RegExp(r'^[,: -]+|[,.!?]+$'),'').replaceAll(RegExp(r'\s+'),' ');
 Future<void> schedule(Task t)async{
  if(t.due==null||t.done)return;final a=notices.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
  final granted=await a?.requestNotificationsPermission();if(granted==false)throw Exception('notification permission is disabled');
  final when=tz.TZDateTime.from(t.due!,tz.local);if(!when.isAfter(tz.TZDateTime.now(tz.local)))throw Exception('time must be in the future');
  const details=NotificationDetails(android:AndroidNotificationDetails('asta_tasks','ASTA task reminders',channelDescription:'Task reminders',importance:Importance.max,priority:Priority.high));
  if(t.id==0)t.id=nextId++;await notices.zonedSchedule(t.id,'ASTA reminder',t.title,when,details,androidScheduleMode:AndroidScheduleMode.inexactAllowWhileIdle);await saveTasks();
 }
 Future<void> cancel(Task t)async{if(t.id!=0){await notices.cancel(t.id);t.id=0;}}
 Future<String> addTask(String s)async{
  final name=clean(s);if(name.isEmpty)return 'What task shall I add?';final d=dueFrom(s);
  final q=s.toLowerCase();final priority=RegExp(r'\bhigh(?:\s+priority)?\b').hasMatch(q)?'High':RegExp(r'\blow(?:\s+priority)?\b').hasMatch(q)?'Low':RegExp(r'\bmedium(?:\s+priority)?\b').hasMatch(q)?'Medium':'Normal';final t=Task(name,priority,false,due:d);tasks.insert(0,t);await saveTasks();
  if(d!=null){try{await schedule(t);return 'Certainly, '+who+'. I added '+name+' and scheduled a reminder for '+DateFormat('EEE d MMM, h:mm a').format(d)+'.';}catch(e){return 'Task saved, but reminder could not be scheduled: '+e.toString();}}
  return 'Added '+name+' to your tasks. Tell me a date and time if you need a reminder.';
 }
 String target(String s,List<String> words){var v=s.toLowerCase();for(final w in words){v=v.replaceAll(RegExp('\\b'+RegExp.escape(w)+'\\b'),' ');}return v.replaceAll(RegExp(r'\b(today|tomorrow|at\s+\d{1,2}(:\d{2})?\s*(am|pm)?)\b'),' ').replaceAll(RegExp(r'[^a-z0-9 ]'),' ').replaceAll(RegExp(r'\s+'),' ').trim();}
 Future<String> taskCommand(String s)async{
  final q=s.toLowerCase();
  if(q.contains('pending')||q.contains('upcoming')||q.contains('next task')||q.contains('task list')||q.contains('my tasks')||q.contains('today')){
   final p=tasks.where((x)=>!x.done).toList();if(p.isEmpty)return 'You have no pending tasks, '+who+'.';
   final show=q.contains('next task')?p.take(1).toList():q.contains('today')?p.where((x)=>x.due!=null&&DateUtils.isSameDay(x.due,DateTime.now())).toList():p.take(8).toList();
   if(show.isEmpty)return 'No tasks are scheduled for today.';
   return show.asMap().entries.map((e)=> (e.key+1).toString()+'. '+e.value.title+(e.value.due==null?'':' — '+DateFormat('EEE h:mm a').format(e.value.due!))).join('\n');
  }
  final done=RegExp(r'\b(complete|finish|done)\b').hasMatch(q),del=RegExp(r'\b(delete|remove|cancel)\b').hasMatch(q),edit=RegExp(r'\b(reschedule|move|rename|edit)\b').hasMatch(q);
  if(done||del||edit){
   final key=target(s,['complete','finish','done','delete','remove','cancel','reschedule','move','rename','edit','task','the']);final i=tasks.indexWhere((x)=>!x.done&&(key.isEmpty||x.title.toLowerCase().contains(key)));
   if(i<0)return 'I could not identify that task. Include words from its title.';
   final t=tasks[i];if(done){t.done=true;await cancel(t);await saveTasks();return 'Completed '+t.title+'.';}
   if(del){await cancel(t);tasks.removeAt(i);await saveTasks();return 'Deleted '+t.title+'.';}
   final d=dueFrom(s);if(d!=null){await cancel(t);t.due=d;await saveTasks();try{await schedule(t);return 'Rescheduled '+t.title+' for '+DateFormat('EEE d MMM, h:mm a').format(d)+'.';}catch(e){return 'Updated task, but reminder failed: '+e.toString();}}
   final p=s.split(RegExp(r'\bto\b',caseSensitive:false));if(p.length>1){t.title=p.last.trim();await saveTasks();return 'Renamed task to '+t.title+'.';}
   return 'Please provide the new task title or reminder time.';
  }
  return addTask(s);
 }
 Future<String> noteCommand(String s)async{
  final q=s.toLowerCase();
  if(q.contains('find note')||q.contains('search note')||q.contains('show note')||q=='my notes'){
   if(notes.isEmpty)return 'No saved notes yet.';final k=target(s,['asta','find','search','show','note','notes','my','about','for']);
   final found=k.isEmpty?notes:notes.where((x)=>x.toLowerCase().contains(k)).toList();return found.isEmpty?'No matching note found.':found.take(6).map((x)=>'• '+x).join('\n');
  }
  if(q.contains('delete note')||q.contains('remove note')){final k=target(s,['asta','delete','remove','note','the']);final i=notes.indexWhere((x)=>k.isEmpty||x.toLowerCase().contains(k));if(i<0)return 'Note not found.';notes.removeAt(i);await saveNotes();return 'Note deleted.';}
  if(q.contains('edit note')||q.contains('update note')){final p=s.split(RegExp(r'\bto\b',caseSensitive:false));if(p.length<2)return 'Say: edit note [old words] to [new note].';final k=target(p.first,['asta','edit','update','note','the']);final i=notes.indexWhere((x)=>x.toLowerCase().contains(k));if(i<0)return 'Note not found.';notes[i]=p.last.trim();await saveNotes();return 'Note updated.';}
  final v=s.replaceFirst(RegExp(r'^(asta[, ]*)?',caseSensitive:false),'').replaceFirst(RegExp(r'^(save this in my notes|save to notes|add a note|save note)\s*:?\s*',caseSensitive:false),'').trim();
  if(v.isEmpty)return 'What should I save in your notes?';notes.insert(0,v);await saveNotes();return 'Saved in your notes, '+who+'.';
 }
 Future<String?> openApp(String s)async{
  final m=RegExp(r'^(?:asta[, ]*)?(?:please\s+)?(?:open|launch|start)\s+(.+)$',caseSensitive:false).firstMatch(s.trim());if(m==null)return null;
  final n=m.group(1)!.toLowerCase().replaceAll(RegExp(r'[.!?]+$'),'');
  const apps={'google':'com.google.android.googlequicksearchbox','google search':'com.google.android.googlequicksearchbox','google app':'com.google.android.googlequicksearchbox','whatsapp':'com.whatsapp','youtube':'com.google.android.youtube','chrome':'com.android.chrome','camera':'com.android.camera','settings':'com.android.settings','play store':'com.android.vending','gmail':'com.google.android.gm','maps':'com.google.android.apps.maps','instagram':'com.instagram.android','telegram':'org.telegram.messenger','calculator':'com.google.android.calculator'};
  final pkg=apps[n];if(pkg==null)return 'No offline shortcut for '+n+' yet.';
  try{await AndroidIntent(action:'android.intent.action.MAIN',category:'android.intent.category.LAUNCHER',package:pkg).launch();return 'Opening '+n+'.';}catch(_){return n+' is not installed or Android blocked the launch.';}
 }
 Future<String> reply(String s)async{
  final q=s.toLowerCase().trim(),opened=await openApp(s);if(opened!=null)return opened;
  if(RegExp(r'\b(save this in my notes|save to notes|add a note|save note|take a note|write a note|note this|remember this|remember that|find note|search note|show note|my notes|delete note|remove note|edit note|update note)\b').hasMatch(q))return noteCommand(s);
  if(RegExp(r'\b(remind me|create me a task|make me a task|add me a task|add task|add a task|create task|create a task|task:|complete task|finish task|delete task|remove task|cancel task|reschedule task|move task|pending tasks|upcoming tasks|next task|task list|my tasks|tasks today)\b').hasMatch(q))return taskCommand(s);
  if(q=='hi'||q=='hey'||q.contains('hello'))return 'Greetings, '+who+'. '+bot+' is at your service.';
  if(q.contains('who are you')||q.contains('your name'))return 'I am '+bot+', Advanced Smart Technology Assistant.';
  if(q.contains('time'))return 'The time is '+DateFormat('h:mm a').format(DateTime.now())+'.';
  if(q.contains('date')||q=='today')return 'Today is '+DateFormat('EEEE d MMMM y').format(DateTime.now())+'.';
  if(q.contains('thank'))return 'You are most welcome, '+who+'.';
  if(q.contains('help'))return 'I can manage tasks and notes, schedule reminders, open supported apps and speak replies. Offline commands are rule-based; connected AI is planned for a later version.';
  return 'My offline understanding is limited, '+who+'. Connected AI is planned for a later upgrade.';
 }
 Future<void> send()async{final s=msg.text.trim();if(s.isEmpty)return;msg.clear();setState(()=>chat.add(Line(s,true,DateTime.now())));await saveChat();final a=await reply(s);if(!mounted)return;setState(()=>chat.add(Line(a,false,DateTime.now())));await saveChat();await say(a);}
 Future<void> addManualTask()async{final s=taskBox.text.trim();if(s.isEmpty)return;setState(()=>tasks.insert(0,Task(s,'Normal',false)));taskBox.clear();await saveTasks();}
 Future<void> addManualNote()async{final s=noteBox.text.trim();if(s.isEmpty)return;setState(()=>notes.insert(0,s));noteBox.clear();await saveNotes();}
 @override void dispose(){speech.stop();msg.dispose();taskBox.dispose();noteBox.dispose();scroll.dispose();tts.stop();super.dispose();}
 @override Widget build(BuildContext c){final pages=[chatPage(),voicePage(),tasksPage(),notesPage(),settingsPage()];return Scaffold(appBar:AppBar(title:Text(bot,style:const TextStyle(fontWeight:FontWeight.bold,letterSpacing:2)),actions:const [Padding(padding:EdgeInsets.all(16),child:Center(child:Text('V0.7.1')))]),body:loading?const AstaSplash():SafeArea(child:pages[tab]),bottomNavigationBar:NavigationBar(selectedIndex:tab,onDestinationSelected:(v)=>setState(()=>tab=v),destinations:const [NavigationDestination(icon:Icon(Icons.chat),label:'Chat'),NavigationDestination(icon:Icon(Icons.graphic_eq),label:'Voice'),NavigationDestination(icon:Icon(Icons.checklist),label:'Tasks'),NavigationDestination(icon:Icon(Icons.notes),label:'Notes'),NavigationDestination(icon:Icon(Icons.settings),label:'Settings')]));}
 Widget chatPage()=>Column(children:[
  const ListTile(leading:Icon(Icons.circle,color:Colors.greenAccent,size:12),title:Text('Ready to assist · Offline mode')),
  Expanded(child:ListView.builder(controller:scroll,padding:const EdgeInsets.all(12),itemCount:chat.length,itemBuilder:(c,i){final x=chat[i];return Align(alignment:x.mine?Alignment.centerRight:Alignment.centerLeft,child:ClipRRect(borderRadius:BorderRadius.circular(18),child:ui.BackdropFilter(filter:ui.ImageFilter.blur(sigmaX:7,sigmaY:7),child:Container(constraints:BoxConstraints(maxWidth:MediaQuery.of(context).size.width*.82),margin:const EdgeInsets.only(bottom:10),padding:const EdgeInsets.all(13),decoration:BoxDecoration(color:x.mine?const Color(0xCC303D70):const Color(0x991B2340),border:Border.all(color:Colors.white.withOpacity(.12)),borderRadius:BorderRadius.circular(18)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(x.text),Text(DateFormat('h:mm a').format(x.time),style:const TextStyle(fontSize:10,color:Colors.white38))]))));})),
  Padding(padding:const EdgeInsets.all(8),child:Row(children:[IconButton.filledTonal(onPressed:toggleListening,tooltip:listening?'Stop listening':'Speak to ASTA',icon:Icon(listening?Icons.mic:Icons.mic_none,color:listening?Colors.redAccent:null)),Expanded(child:TextField(controller:msg,onSubmitted:(_)=>send(),decoration:InputDecoration(hintText:listening?'Listening...':'Message ASTA...'))),IconButton.filled(onPressed:send,icon:const Icon(Icons.send))]))
 ]);

 Widget voicePage()=>Center(child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[const Icon(Icons.graphic_eq,size:120,color:accent),const SizedBox(height:24),Text(voiceMode?(listening?'Listening...':'Voice session active'):'Speak naturally with ASTA'),const SizedBox(height:24),FilledButton.icon(onPressed:voiceMode?stopVoiceMode:startVoiceMode,icon:Icon(voiceMode?Icons.stop:Icons.mic),label:Text(voiceMode?'End voice session':'Summon ASTA'))]));
 Widget tasksPage(){final pending=tasks.where((x)=>!x.done).length;return Padding(padding:const EdgeInsets.all(14),child:Column(children:[
  Text('Tasks · '+pending.toString()+' pending',style:Theme.of(context).textTheme.headlineSmall),
  Row(children:[Expanded(child:TextField(controller:taskBox,onSubmitted:(_)=>addManualTask(),decoration:const InputDecoration(hintText:'Add a task'))),IconButton(onPressed:addManualTask,icon:const Icon(Icons.add))]),
  Expanded(child:ListView.builder(itemCount:tasks.length,itemBuilder:(c,i){final t=tasks[i];return Card(color:panel,child:ListTile(leading:Checkbox(value:t.done,onChanged:(v)async{setState(()=>t.done=v??false);if(t.done)await cancel(t);await saveTasks();}),title:Text(t.title,style:TextStyle(decoration:t.done?TextDecoration.lineThrough:null)),subtitle:Text(t.priority+' · '+(t.due==null?'No reminder':DateFormat('d MMM h:mm a').format(t.due!))),onLongPress:()async{await cancel(t);setState(()=>tasks.removeAt(i));await saveTasks();},trailing:PopupMenuButton<String>(onSelected:(v)async{setState(()=>t.priority=v);await saveTasks();},itemBuilder:(_)=>['Low','Normal','High'].map((v)=>PopupMenuItem(value:v,child:Text(v))).toList())));})),
  const Text('Long-press a task to delete it. Use chat for task commands.')
 ]));}
 Widget notesPage()=>Padding(padding:const EdgeInsets.all(14),child:Column(children:[
  TextField(controller:noteBox,minLines:2,maxLines:4,decoration:const InputDecoration(hintText:'Write a note')),
  Align(alignment:Alignment.centerRight,child:FilledButton(onPressed:addManualNote,child:const Text('Save note'))),
  Expanded(child:ListView.builder(itemCount:notes.length,itemBuilder:(c,i)=>Card(color:panel,child:ListTile(title:Text(notes[i]),trailing:IconButton(icon:const Icon(Icons.delete),onPressed:()async{setState(()=>notes.removeAt(i));await saveNotes();})))) )
 ]));
 Widget settingsPage()=>ListView(padding:const EdgeInsets.all(14),children:[
  Text('Personalisation',style:Theme.of(context).textTheme.headlineSmall),
  TextFormField(initialValue:bot,decoration:const InputDecoration(labelText:'Assistant name'),onChanged:(v){bot=v.trim().isEmpty?'ASTA':v.trim();savePrefs();setState((){});}),
  DropdownButtonFormField<String>(value:title,decoration:const InputDecoration(labelText:'How ASTA addresses you'),items:['Master','Lord','Sir','My Lord','Custom'].map((v)=>DropdownMenuItem(value:v,child:Text(v))).toList(),onChanged:(v)async{if(v!=null){setState(()=>title=v);await savePrefs();}}),
  if(title=='Custom')TextFormField(initialValue:custom,decoration:const InputDecoration(labelText:'Custom title'),onChanged:(v){custom=v;savePrefs();}),
  const SizedBox(height:18),Text('Voice',style:Theme.of(context).textTheme.headlineSmall),
  SwitchListTile(value:speak,onChanged:(v)async{setState(()=>speak=v);await savePrefs();},title:const Text('Speak replies')),
  DropdownButtonFormField<String>(value:voices.any((v)=>(v['name']??'')+'|'+(v['locale']??'')==voiceKey)?voiceKey:'',decoration:const InputDecoration(labelText:'Installed English voice'),items:[const DropdownMenuItem(value:'',child:Text('System default')),...voices.map((v)=>DropdownMenuItem(value:(v['name']??'')+'|'+(v['locale']??''),child:Text((v['name']??'')+' ('+(v['locale']??'')+')')))],onChanged:(v)async{voiceKey=v??'';for(final x in voices){if((x['name']??'')+'|'+(x['locale']??'')==voiceKey){await tts.setVoice(x);break;}}await savePrefs();}),
  Text('Speech rate '+rate.toStringAsFixed(2)),Slider(value:rate,min:.3,max:.6,onChanged:(v)=>setState(()=>rate=v),onChangeEnd:(_)async{await savePrefs();await tts.setSpeechRate(rate);}),
  Text('Pitch '+pitch.toStringAsFixed(2)),Slider(value:pitch,min:.65,max:1.15,onChanged:(v)=>setState(()=>pitch=v),onChangeEnd:(_)async{await savePrefs();await tts.setPitch(pitch);}),
  OutlinedButton(onPressed:()=>say('Good day, '+who+'. I am '+bot+', at your service.'),child:const Text('Test voice')),
  const SizedBox(height:18),Text('Voice activation',style:Theme.of(context).textTheme.headlineSmall),
  const ListTile(leading:Icon(Icons.hearing),title:Text('Wake word · Hey ASTA'),subtitle:Text('Planned feature. Background listening requires a dedicated Android service and microphone permission.')),
  const SizedBox(height:18),Text('Reminders',style:Theme.of(context).textTheme.headlineSmall),
  ListTile(title:const Text('Android notification permission'),subtitle:Text(noticeOk?'Granted or not required':'Check Android app notification settings'),trailing:IconButton(onPressed:initNotifications,icon:const Icon(Icons.refresh))),
  const Text('Reminders use inexact Android scheduling. Battery optimisation and ColorOS settings can delay notifications.',style:TextStyle(color:Colors.white54)),
  const SizedBox(height:18),Text(speechReady?'Speech input is available. Tap the microphone in Chat to dictate.':'Speech recognition may not be supported by this phone or its installed speech service. The keyboard always remains available.'),
  const SizedBox(height:18),OutlinedButton(onPressed:()async{setState(()=>chat=[Line('Chat history cleared.',false,DateTime.now())]);await saveChat();},child:const Text('Clear chat history')),
  Center(child:Text('ASTA · Version 0.7.1',style:const TextStyle(color:Colors.white38)))
 ]);
}

class AstaSplash extends StatelessWidget {const AstaSplash({super.key});@override Widget build(BuildContext context)=>Container(width:double.infinity,height:double.infinity,decoration:const BoxDecoration(gradient:RadialGradient(center:Alignment(0,-.25),radius:1.1,colors:[Color(0xFF28205B),Color(0xFF10152B),Color(0xFF080B19)])),child:Center(child:Column(mainAxisSize:MainAxisSize.min,children:[Container(width:126,height:126,decoration:BoxDecoration(color:const Color(0xFF17143B),borderRadius:BorderRadius.circular(32),border:Border.all(color:accent.withOpacity(.7),width:1.5),boxShadow:[BoxShadow(color:accent.withOpacity(.25),blurRadius:32,spreadRadius:3)]),child:const Icon(Icons.auto_awesome,size:76,color:Color(0xFFE6D9FF))),const SizedBox(height:24),const Text('ASTA',style:TextStyle(fontSize:34,fontWeight:FontWeight.w800,letterSpacing:8,color:Colors.white)),const SizedBox(height:8),const Text('Advanced Smart Technology Assistant',textAlign:TextAlign.center,style:TextStyle(fontSize:12,letterSpacing:1,color:Color(0xFFB9B2E8))),const SizedBox(height:38),const SizedBox(width:24,height:24,child:CircularProgressIndicator(color:accent,strokeWidth:2))])));}
