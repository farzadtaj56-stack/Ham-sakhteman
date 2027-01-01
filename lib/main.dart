
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:share_plus/share_plus.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

const blue=Color(0xFF3157D5), ink=Color(0xFF172554), green=Color(0xFF059669), red=Color(0xFFDC562E);
void main()=>runApp(const App());
class App extends StatelessWidget{
 const App({super.key});
 @override Widget build(BuildContext context)=>MaterialApp(debugShowCheckedModeBanner:false,title:'هم‌ساختمان',theme:ThemeData(useMaterial3:true,colorScheme:ColorScheme.fromSeed(seedColor:blue),scaffoldBackgroundColor:const Color(0xFFF3F6FC)),home:const Manager());
}
class Manager extends StatefulWidget{const Manager({super.key});@override State<Manager> createState()=>_ManagerState();}
class _ManagerState extends State<Manager>{
 int tab=0;bool loading=true;List<Map<String,dynamic>> units=[];List<Map<String,dynamic>> entries=[];List<Map<String,dynamic>> bills=[];List<Map<String,dynamic>> buildings=[];String activeBuildingId='';bool chargeBillsIssued=false;
 @override void initState(){super.initState();load();}
 int n(dynamic v)=>(v as num?)?.toInt()??0;
 Future<void> load()async{
  final p=await SharedPreferences.getInstance();final a=p.getString('units_v2'),b=p.getString('entries_v2'),d=p.getString('bills_v1');
  final saved=p.getString('buildings_v1');activeBuildingId=p.getString('active_building_v1')??'';
  if(saved!=null){buildings=List<Map<String,dynamic>>.from((jsonDecode(saved) as List).map((e)=>Map<String,dynamic>.from(e)));}
  else{units=a==null?List.generate(12,(i)=>{'number':i+1,'owner':'','resident':'','phone':'','charge':1200000,'paid':0}):List<Map<String,dynamic>>.from((jsonDecode(a) as List).map((e)=>Map<String,dynamic>.from(e)));entries=b==null?[]:List<Map<String,dynamic>>.from((jsonDecode(b) as List).map((e)=>Map<String,dynamic>.from(e)));bills=d==null?[]:List<Map<String,dynamic>>.from((jsonDecode(d) as List).map((e)=>Map<String,dynamic>.from(e)));activeBuildingId='building_default';buildings=[{'id':activeBuildingId,'name':'ساختمان من','units':units,'entries':entries,'bills':bills}];}
  if(buildings.isEmpty){activeBuildingId='building_default';buildings=[{'id':activeBuildingId,'name':'ساختمان من','units':[],'entries':[],'bills':[]}];}
  if(!buildings.any((x)=>(x['id']??'').toString()==activeBuildingId))activeBuildingId=(buildings.first['id']??'building_default').toString();
  _activateBuilding();
  if(mounted)setState(()=>loading=false);
 }
 void _activateBuilding(){final b=buildings.firstWhere((x)=>(x['id']??'').toString()==activeBuildingId,orElse:()=>buildings.first);chargeBillsIssued=b['chargeBillsIssued']==true||(b['bills'] as List? ?? []).any((v)=>v is Map&&v['type']=='charge');units=List<Map<String,dynamic>>.from((b['units'] as List? ?? []).map((e)=>Map<String,dynamic>.from(e)));entries=List<Map<String,dynamic>>.from((b['entries'] as List? ?? []).map((e)=>Map<String,dynamic>.from(e)));bills=List<Map<String,dynamic>>.from((b['bills'] as List? ?? []).map((e)=>Map<String,dynamic>.from(e)));}
 Future<void> save()async{final i=buildings.indexWhere((x)=>(x['id']??'').toString()==activeBuildingId);if(i>=0){buildings[i]['units']=units;buildings[i]['entries']=entries;buildings[i]['bills']=bills;buildings[i]['chargeBillsIssued']=chargeBillsIssued;}final p=await SharedPreferences.getInstance();await p.setString('buildings_v1',jsonEncode(buildings));await p.setString('active_building_v1',activeBuildingId);}
 int get incomes=>entries.where((e)=>e['kind']=='income').fold(0,(s,e)=>s+n(e['amount']));
 int get costs=>entries.where((e)=>e['kind']=='expense').fold(0,(s,e)=>s+n(e['amount']));
 int get balance=>incomes-costs;
 int get billed=>(chargeBillsIssued||bills.any((b)=>b['type']=='charge'))?bills.where((b)=>b['type']=='charge').fold(0,(s,b)=>s+n(b['amount'])):units.fold(0,(s,u)=>s+n(u['charge']));
 int get collected=>(chargeBillsIssued||bills.any((b)=>b['type']=='charge'))?bills.where((b)=>b['type']=='charge'&&b['paid']==true).fold(0,(s,b)=>s+n(b['amount'])):units.fold(0,(s,u)=>s+n(u['paid']));
 int get receivable=>(billed-collected).clamp(0,1<<60);
 String money(int v)=>v.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'),(m)=>m[1]!+',');

 List<int> gregorianToJalali(int gy,int gm,int gd){
  const gdm=[0,31,59,90,120,151,181,212,243,273,304,334];
  int jy;
  if(gy>1600){jy=979;gy-=1600;}else{jy=0;gy-=621;}
  final gy2=gm>2?gy+1:gy;
  int days=365*gy+(gy2+3)~/4-(gy2+99)~/100+(gy2+399)~/400-80+gd+gdm[gm-1];
  jy+=33*(days~/12053);days%=12053;
  jy+=4*(days~/1461);days%=1461;
  if(days>365){jy+=(days-1)~/365;days=(days-1)%365;}
  final jm=days<186?1+days~/31:7+(days-186)~/30;
  final jd=1+(days<186?days%31:(days-186)%30);
  return [jy,jm,jd];
 }
 DateTime jalaliToGregorian(int jy,int jm,int jd){
  jy-=979;
  int days=365*jy+(jy~/33)*8+((jy%33+3)~/4)+78+jd+(jm<7?(jm-1)*31:(jm-7)*30+186);
  int gy=1600+400*(days~/146097);days%=146097;
  if(days>36524){gy+=100*((days-1)~/36524);days=(days-1)%36524;if(days>=365)days++;}
  gy+=4*(days~/1461);days%=1461;
  if(days>365){gy+=(days-1)~/365;days=(days-1)%365;}
  int gd=days+1;
  const md=[31,28,31,30,31,30,31,31,30,31,30,31];
  final leap=(gy%4==0&&gy%100!=0)||gy%400==0;
  int gm=1;
  for(;gm<=12;gm++){final dim=gm==2&&leap?29:md[gm-1];if(gd<=dim)break;gd-=dim;}
  return DateTime(gy,gm,gd,12);
 }
 String two(int v)=>v.toString().padLeft(2,'0');
 String jalaliText(DateTime d){final j=gregorianToJalali(d.year,d.month,d.day);return j[0].toString()+'/'+two(j[1])+'/'+two(j[2]);}
 DateTime? parseJalaliDate(String value){
  final parts=value.trim().replaceAll('-', '/').split('/');
  if(parts.length!=3)return null;
  final y=int.tryParse(normalizeDigits(parts[0])),m=int.tryParse(normalizeDigits(parts[1])),d=int.tryParse(normalizeDigits(parts[2]));
  if(y==null||m==null||d==null||y<1300||y>1500||m<1||m>12||d<1||d>(m<=6?31:(m<=11?30:30)))return null;
  final g=jalaliToGregorian(y,m,d);final check=gregorianToJalali(g.year,g.month,g.day);
  if(check[0]!=y||check[1]!=m||check[2]!=d)return null;
  return g;
 }
 String normalizeDigits(String s){
  const fa='۰۱۲۳۴۵۶۷۸۹',ar='٠١٢٣٤٥٦٧٨٩';
  for(int i=0;i<10;i++){s=s.replaceAll(fa[i],i.toString()).replaceAll(ar[i],i.toString());}
  return s;
 }
 String dateOf(dynamic raw){if(raw==null)return 'تاریخ ثبت نشده';final d=DateTime.fromMillisecondsSinceEpoch(n(raw)).toLocal();return jalaliText(d)+'  '+two(d.hour)+':'+two(d.minute);}
 String billMoney(Map<String,dynamic> b){final amount=n(b['amount']);return (b['currency']??'toman')=='rial'?money(amount*10)+' ریال':money(amount)+' تومان';}

 void toast(String s){if(!mounted)return;ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(s)));}
 String get buildingName=>(buildings.firstWhere((x)=>(x['id']??'').toString()==activeBuildingId,orElse:()=>{'name':'ساختمان من'})['name']??'ساختمان من').toString();
 Future<void> buildingDialog({String? id})async{final idx=id==null?-1:buildings.indexWhere((x)=>(x['id']??'').toString()==id);final c=ctrl(idx<0?'':(buildings[idx]['name']??'').toString());await showDialog(context:context,builder:(ctx)=>Directionality(textDirection:TextDirection.rtl,child:AlertDialog(title:Text(idx<0?'ثبت ساختمان جدید':'ویرایش نام ساختمان'),content:field(c,'نام ساختمان'),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('انصراف')),FilledButton(onPressed:()async{if(c.text.trim().isEmpty){toast('نام ساختمان را وارد کنید.');return;}if(idx<0){final newId=DateTime.now().microsecondsSinceEpoch.toString();buildings.add({'id':newId,'name':c.text.trim(),'units':List.generate(12,(i)=>{'number':i+1,'owner':'','resident':'','phone':'','charge':1200000,'paid':0}),'entries':<Map<String,dynamic>>[],'bills':<Map<String,dynamic>>[]});activeBuildingId=newId;_activateBuilding();}else{buildings[idx]['name']=c.text.trim();}await save();if(mounted)setState(()=>tab=0);if(ctx.mounted)Navigator.pop(ctx);},child:const Text('ذخیره'))])));c.dispose();}
 Future<void> switchBuilding(String id)async{await save();activeBuildingId=id;_activateBuilding();final p=await SharedPreferences.getInstance();await p.setString('active_building_v1',id);if(mounted)setState(()=>tab=0);}
 Future<void> deleteBuilding(String id)async{if(buildings.length<2){toast('حداقل یک ساختمان باید باقی بماند.');return;}final b=buildings.firstWhere((x)=>(x['id']??'').toString()==id);final ok=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(title:const Text('حذف ساختمان'),content:Text('ساختمان «'+(b['name']??'').toString()+'» و تمام اطلاعات آن حذف می‌شود. ادامه می‌دهید؟'),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('انصراف')),FilledButton(onPressed:()=>Navigator.pop(c,true),child:const Text('حذف کامل'))]));if(ok==true){buildings.removeWhere((x)=>(x['id']??'').toString()==id);if(activeBuildingId==id){activeBuildingId=(buildings.first['id']??'').toString();_activateBuilding();}await save();if(mounted)setState((){});}}
 @override Widget build(BuildContext context){
  final pages=[home(),unitPage(),cashPage(),balanceSheet(),morePage(),billPage()];
  return Directionality(textDirection:TextDirection.rtl,child:Scaffold(drawer:appDrawer(),appBar:AppBar(backgroundColor:Colors.white,leading:Builder(builder:(c)=>IconButton(icon:const Icon(Icons.menu,color:ink),onPressed:()=>Scaffold.of(c).openDrawer())),title:const Row(children:[Icon(Icons.apartment,color:blue),SizedBox(width:8),Text('هم‌ساختمان',style:TextStyle(color:ink,fontWeight:FontWeight.bold))])),body:loading?const Center(child:CircularProgressIndicator()):SafeArea(child:pages[tab]),bottomNavigationBar:NavigationBar(selectedIndex:tab<5?tab:4,onDestinationSelected:(v)=>setState(()=>tab=v),destinations:const[
   NavigationDestination(icon:Icon(Icons.home_outlined),label:'خانه'),NavigationDestination(icon:Icon(Icons.people_outline),label:'واحدها'),NavigationDestination(icon:Icon(Icons.account_balance_wallet_outlined),label:'صندوق'),NavigationDestination(icon:Icon(Icons.assessment_outlined),label:'بیلان'),NavigationDestination(icon:Icon(Icons.grid_view),label:'بیشتر') ])));
 }
 Widget stat(String title,int value,Color color,{String unit='تومان'})=>Expanded(child:Card(color:Colors.white,elevation:0,child:Padding(padding:const EdgeInsets.all(13),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Icon(Icons.account_balance_wallet,color:color),const SizedBox(height:5),Text(title,style:const TextStyle(fontSize:12)),Text(money(value),style:const TextStyle(fontWeight:FontWeight.bold,fontSize:17,color:ink)),Text(unit,style:const TextStyle(fontSize:11,color:Colors.black54))]))));
 Widget tile(String title,String subtitle,IconData icon,VoidCallback action)=>Card(color:Colors.white,elevation:0,child:ListTile(leading:Icon(icon,color:blue),title:Text(title,style:const TextStyle(fontWeight:FontWeight.bold)),subtitle:Text(subtitle),trailing:const Icon(Icons.chevron_left),onTap:action));
 Widget header(String title)=>Padding(padding:const EdgeInsets.only(bottom:12),child:Text(title,style:const TextStyle(fontSize:20,fontWeight:FontWeight.bold,color:ink)));
 Widget home()=>ListView(padding:const EdgeInsets.all(16),children:[
  Container(padding:const EdgeInsets.all(22),decoration:BoxDecoration(gradient:const LinearGradient(colors:[Color(0xFF1D4ED8),Color(0xFF7C3AED)]),borderRadius:BorderRadius.circular(22)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const Text('پنل مدیریت ساختمان',style:TextStyle(color:Colors.white70)),const SizedBox(height:8),Text(buildingName,style:TextStyle(color:Colors.white,fontSize:23,fontWeight:FontWeight.bold)),Text(units.length.toString()+' واحد • موجودی صندوق: '+money(balance)+' تومان',style:const TextStyle(color:Colors.white))])),
  const SizedBox(height:14),Row(children:[stat('موجودی صندوق',balance,balance>=0?green:red),stat('بدهی شارژ واحدها',receivable,red)]),Row(children:[stat('کل درآمد',incomes,green),stat('کل هزینه',costs,red)]),
  const SizedBox(height:12),tile('صندوق ساختمان','موجودی و تمام دریافت‌ها و پرداخت‌ها',Icons.account_balance,()=>setState(()=>tab=2)),tile('بیلان ساختمان','خلاصه درآمد، هزینه و مطالبات',Icons.assessment,()=>setState(()=>tab=3)),tile('صدور قبض / شارژ','صدور سند بدهکار، بستانکار یا شارژ واحدها',Icons.receipt_long,issueHub),tile('ثبت درآمد یا هزینه','ثبت در صندوق و دفتر مالی',Icons.add_card,entryDialog),tile('پشتیبان‌گیری','تهیه فایل پشتیبان از اطلاعات',Icons.backup,backup),
  const Padding(padding:EdgeInsets.all(12),child:Text('اطلاعات روی همین گوشی ذخیره می‌شود. فایل پشتیبان را در جای امن نگه دارید.',style:TextStyle(color:Colors.black54,fontSize:12)))
 ]);
 Widget unitPage()=>ListView(padding:const EdgeInsets.all(16),children:[
  Row(children:[Expanded(child:header('واحدهای ساختمان')),IconButton(onPressed:bulkDialog,icon:const Icon(Icons.price_change,color:blue))]),const Text('برای ویرایش مشخصات یا ثبت دریافت شارژ، واحد را انتخاب کنید.'),
  ...units.asMap().entries.map((x){final u=x.value;final d=(n(u['charge'])-n(u['paid'])).clamp(0,1<<60).toInt();final resident=(u['resident']??'').toString();return Card(color:Colors.white,elevation:0,child:ListTile(leading:CircleAvatar(child:Text(u['number'].toString())),title:Text('واحد '+u['number'].toString()+' • '+(resident.isEmpty?'بدون نام ساکن':resident)),subtitle:Text('شارژ: '+money(n(u['charge']))+' | پرداخت: '+money(n(u['paid']))+' تومان\n'+(d>0?'بدهی: '+money(d)+' تومان':'تسویه شده')),isThreeLine:true,trailing:const Icon(Icons.edit,color:blue),onTap:()=>unitDialog(x.key)));}),
  OutlinedButton.icon(onPressed:addUnit,icon:const Icon(Icons.add),label:const Text('افزودن واحد'))
 ]);
 TextEditingController ctrl(String value)=>TextEditingController(text:value);
 Widget field(TextEditingController c,String label,{TextInputType type=TextInputType.text})=>Padding(padding:const EdgeInsets.only(bottom:10),child:TextField(controller:c,keyboardType:type,decoration:InputDecoration(labelText:label,border:const OutlineInputBorder(),isDense:true)));
 int parse(String s)=>int.tryParse(normalizeDigits(s).replaceAll(',','').replaceAll('٬','').replaceAll('،','').trim())??0;
 int amountToToman(String raw,String currency){final v=parse(raw);return currency=='rial'?(v/10).round():v;}
 Future<void> unitDialog(int i)async{
  final u=units[i];final owner=ctrl(u['owner']??'');final resident=ctrl(u['resident']??'');final phone=ctrl(u['phone']??'');final charge=ctrl(u['charge'].toString());final paidC=ctrl(u['paid'].toString());
  await showDialog(context:context,builder:(c)=>Directionality(textDirection:TextDirection.rtl,child:AlertDialog(title:Text('ویرایش واحد '+u['number'].toString()),content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[field(owner,'نام مالک'),field(resident,'نام ساکن / مستأجر'),field(phone,'شماره موبایل',type:TextInputType.phone),field(charge,'شارژ ماهانه (تومان)',type:TextInputType.number),field(paidC,'مجموع پرداخت‌شده تا امروز (تومان)',type:TextInputType.number)])),actions:[TextButton(onPressed:()=>Navigator.pop(c),child:const Text('انصراف')),FilledButton(onPressed:()async{
   final oldPaid=n(u['paid']),newPaid=parse(paidC.text),delta=newPaid-oldPaid;
   units[i]={'number':u['number'],'owner':owner.text.trim(),'resident':resident.text.trim(),'phone':phone.text.trim(),'charge':parse(charge.text),'paid':newPaid};
   if(delta>0)entries.add({'title':'دریافت شارژ واحد '+u['number'].toString(),'amount':delta,'kind':'income','timestamp':DateTime.now().millisecondsSinceEpoch,'source':'unit'});
   if(delta<0)entries.add({'title':'اصلاح/برگشت پرداخت واحد '+u['number'].toString(),'amount':-delta,'kind':'expense','timestamp':DateTime.now().millisecondsSinceEpoch,'source':'unit_adjustment'});
   await save();if(mounted)setState((){});if(c.mounted)Navigator.pop(c);
  },child:const Text('ذخیره'))])));
  owner.dispose();resident.dispose();phone.dispose();charge.dispose();paidC.dispose();
 }
 Future<void> addUnit()async{units.add({'number':units.length+1,'owner':'','resident':'','phone':'','charge':0,'paid':0});await save();if(mounted)setState((){});}
 Future<void> bulkDialog()async{final c=ctrl(units.isEmpty?'0':units.first['charge'].toString());await showDialog(context:context,builder:(ctx)=>Directionality(textDirection:TextDirection.rtl,child:AlertDialog(title:const Text('شارژ همه واحدها'),content:field(c,'مبلغ شارژ (تومان)',type:TextInputType.number),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('انصراف')),FilledButton(onPressed:()async{for(final u in units){u['charge']=parse(c.text);}await save();if(mounted)setState((){});if(ctx.mounted)Navigator.pop(ctx);},child:const Text('ثبت'))])));c.dispose();}
 Widget cashPage()=>ListView(padding:const EdgeInsets.all(16),children:[
  header('صندوق ساختمان'),
  Card(color:balance>=0?const Color(0xFFE8F7F0):const Color(0xFFFFEFEB),elevation:0,child:Padding(padding:const EdgeInsets.all(20),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const Text('موجودی فعلی صندوق',style:TextStyle(color:ink)),const SizedBox(height:8),Text(money(balance)+' تومان',style:TextStyle(fontSize:27,fontWeight:FontWeight.bold,color:balance>=0?green:red)),const Text('مجموع دریافت‌ها منهای مجموع پرداخت‌ها',style:TextStyle(fontSize:12,color:Colors.black54))]))),
  Row(children:[stat('دریافت‌ها',incomes,green),stat('پرداخت‌ها',costs,red)]),
  Row(children:[Expanded(child:Text('گردش صندوق ('+entries.length.toString()+' مورد)',style:const TextStyle(fontWeight:FontWeight.bold,fontSize:17))),IconButton(onPressed:entryDialog,icon:const Icon(Icons.add_circle,color:blue,size:30))]),
  if(entries.isEmpty)const Card(color:Colors.white,child:Padding(padding:EdgeInsets.all(20),child:Text('هنوز گردش مالی ثبت نشده است.'))),
  ...entries.asMap().entries.toList().reversed.map((x)=>transactionTile(x.key,x.value))
 ]);
 Widget transactionTile(int index,Map<String,dynamic> e){final inc=e['kind']=='income';final hasPhoto=(e['receiptPath']??'').toString().isNotEmpty;return Card(color:Colors.white,elevation:0,child:ListTile(leading:CircleAvatar(backgroundColor:(inc?green:red).withOpacity(.12),child:Icon(inc?Icons.south:Icons.north,color:inc?green:red)),title:Text((e['title']??'بدون شرح').toString()),subtitle:Text((inc?'دریافت':'پرداخت')+' • '+dateOf(e['timestamp'])+(hasPhoto?' • فاکتور پیوست دارد':'')),isThreeLine:true,trailing:Column(mainAxisAlignment:MainAxisAlignment.center,crossAxisAlignment:CrossAxisAlignment.end,children:[Text((inc?'+':'−')+money(n(e['amount'])),style:TextStyle(fontWeight:FontWeight.bold,color:inc?green:red)),const Text('تومان',style:TextStyle(fontSize:10))]),onTap:()=>entryDialog(editIndex:index),onLongPress:()=>deleteEntry(index)));}
 Future<void> showEntry(int i)async{final e=entries[i];final path=(e['receiptPath']??'').toString();await showDialog(context:context,builder:(c)=>AlertDialog(title:Text((e['title']??'جزئیات تراکنش').toString()),content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[Text((e['kind']=='income'?'دریافت':'پرداخت')+' • '+money(n(e['amount']))+' تومان'),Text(dateOf(e['timestamp'])),if(path.isNotEmpty&&File(path).existsSync())... [const SizedBox(height:12),ClipRRect(borderRadius:BorderRadius.circular(12),child:Image.file(File(path),height:220,fit:BoxFit.contain))] else const Padding(padding:EdgeInsets.only(top:12),child:Text('تصویر فاکتوری ثبت نشده.'))])),actions:[TextButton(onPressed:()=>Navigator.pop(c),child:const Text('بستن'))]));}
 Future<void> deleteEntry(int i)async{final ok=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(title:const Text('حذف تراکنش'),content:const Text('این مورد از صندوق حذف شود؟ موجودی صندوق نیز تغییر می‌کند.'),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('انصراف')),FilledButton(onPressed:()=>Navigator.pop(c,true),child:const Text('حذف'))]));if(ok==true){entries.removeAt(i);await save();if(mounted)setState((){});}}
 Widget balanceSheet()=>ListView(padding:const EdgeInsets.all(16),children:[
  header('بیلان مالی ساختمان'),
  Card(color:Colors.white,elevation:0,child:Padding(padding:const EdgeInsets.all(16),child:Column(children:[
   const Text('خلاصه وضعیت مالی',style:TextStyle(fontSize:17,fontWeight:FontWeight.bold,color:ink)),const Divider(),
   line('موجودی صندوق',balance,balance>=0?green:red),line('جمع کل درآمدها',incomes,green),line('جمع کل هزینه‌ها',costs,red),const Divider(),
   line('شارژ تعیین‌شده واحدها',billed,ink),line('مبالغ پرداخت‌شده واحدها',collected,green),line('مانده مطالبات شارژ',receivable,red),
   const Divider(),line('تعداد واحدها',units.length,ink,suffix:'واحد'),line('تعداد تراکنش‌ها',entries.length,ink,suffix:'مورد')
  ]))),
  const Padding(padding:EdgeInsets.only(top:12,bottom:8),child:Text('توضیح: موجودی صندوق از مجموع تراکنش‌های ثبت‌شده (دریافت منهای پرداخت) محاسبه می‌شود. مطالبات شارژ واحدها جداگانه نمایش داده می‌شود و تا زمان ثبت دریافت، جزو موجودی صندوق نیست.',style:TextStyle(fontSize:12,color:Colors.black54))),
  FilledButton.icon(onPressed:backup,icon:const Icon(Icons.backup),label:const Text('پشتیبان‌گیری از بیلان و اطلاعات'))
 ]);
 Widget line(String title,int value,Color color,{String suffix='تومان'})=>Padding(padding:const EdgeInsets.symmetric(vertical:7),child:Row(children:[Expanded(child:Text(title)),Text(money(value)+' '+suffix,style:TextStyle(fontWeight:FontWeight.bold,color:color))]));
 Future<void> entryDialog({int? editIndex})async{
  final old=editIndex==null?null:entries[editIndex];final title=TextEditingController(text:(old?['title']??'').toString()),amount=TextEditingController(text:old==null?'':n(old['amount']).toString());String kind=(old?['kind']??'expense').toString();XFile? photo;
  await showDialog(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,refresh)=>Directionality(textDirection:TextDirection.rtl,child:AlertDialog(title:Text(editIndex==null?'ثبت دریافت / پرداخت صندوق':'ویرایش تراکنش مالی'),content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[field(title,'شرح تراکنش'),field(amount,'مبلغ (تومان)',type:TextInputType.number),DropdownButtonFormField<String>(value:kind,items:const[DropdownMenuItem(value:'income',child:Text('دریافت / درآمد')),DropdownMenuItem(value:'expense',child:Text('پرداخت / هزینه'))],onChanged:(v)=>refresh(()=>kind=v??'expense')),const SizedBox(height:10),Wrap(spacing:5,children:[OutlinedButton.icon(onPressed:()async{final x=await ImagePicker().pickImage(source:ImageSource.camera,imageQuality:82);if(x!=null)refresh(()=>photo=x);},icon:const Icon(Icons.camera_alt),label:const Text('دوربین')),OutlinedButton.icon(onPressed:()async{final x=await ImagePicker().pickImage(source:ImageSource.gallery,imageQuality:82);if(x!=null)refresh(()=>photo=x);},icon:const Icon(Icons.photo_library),label:const Text('گالری'))]),if(photo!=null)Text(photo!.name,style:const TextStyle(fontSize:12,color:green))])),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('انصراف')),FilledButton(onPressed:()async{if(title.text.trim().isEmpty||parse(amount.text)<=0){toast('شرح و مبلغ معتبر وارد کنید.');return;}String? savedPhoto;if(photo!=null){final dir=await getApplicationDocumentsDirectory();final folder=Directory(dir.path+'/receipts');await folder.create(recursive:true);final ext=photo!.name.contains('.')?photo!.name.split('.').last:'jpg';final dest=folder.path+'/receipt_'+DateTime.now().microsecondsSinceEpoch.toString()+'.'+ext;savedPhoto=(await File(photo!.path).copy(dest)).path;}final record={'title':title.text.trim(),'amount':parse(amount.text),'kind':kind,'timestamp':DateTime.now().millisecondsSinceEpoch,'source':old?['source']??'manual','receiptPath':savedPhoto??(old?['receiptPath']??'')};if(editIndex==null){entries.add(record);}else{entries[editIndex]=record;}await save();if(mounted)setState((){});if(ctx.mounted)Navigator.pop(ctx);},child:const Text('ثبت در صندوق'))]))));
  title.dispose();amount.dispose();
 }
 Future<void> backup()async{
  try{final font=await PdfGoogleFonts.notoNaskhArabicRegular();final doc=pw.Document();doc.addPage(pw.MultiPage(build:(ctx)=>[
   pw.Directionality(textDirection:pw.TextDirection.rtl,child:pw.Column(crossAxisAlignment:pw.CrossAxisAlignment.start,children:[
    pw.Text('گزارش مالی '+buildingName,style:pw.TextStyle(font:font,fontSize:18)),pw.SizedBox(height:8),pw.Text('تاریخ تهیه: '+DateTime.now().toString(),style:pw.TextStyle(font:font,fontSize:9)),pw.Divider(),
    ...[['موجودی صندوق',balance],['مجموع دریافت‌ها',incomes],['مجموع پرداخت‌ها',costs],['مطالبات شارژ',receivable],['تعداد واحدها',units.length],['تعداد تراکنش‌ها',entries.length],['تعداد قبوض و اسناد',bills.length]].map((x)=>pw.Padding(padding:const pw.EdgeInsets.symmetric(vertical:3),child:pw.Text(x[0].toString()+': '+money(x[1] as int),style:pw.TextStyle(font:font,fontSize:10)))),pw.Divider(),
    pw.Text('گردش صندوق',style:pw.TextStyle(font:font,fontSize:14)),
    ...entries.expand((e){final path=(e['receiptPath']??'').toString();final widgets=<pw.Widget>[pw.Padding(padding:const pw.EdgeInsets.symmetric(vertical:3),child:pw.Text((e['kind']=='income'?'دریافت: ':'پرداخت: ')+(e['title']??'').toString()+' | '+money(n(e['amount']))+' تومان | '+dateOf(e['timestamp']),style:pw.TextStyle(font:font,fontSize:9)))];if(path.isNotEmpty&&File(path).existsSync())widgets.add(pw.Padding(padding:const pw.EdgeInsets.only(bottom:8),child:pw.Image(pw.MemoryImage(File(path).readAsBytesSync()),height:120)));return widgets;}),
    pw.Divider(),pw.Text('وضعیت واحدها',style:pw.TextStyle(font:font,fontSize:14)),
    ...units.map((u)=>pw.Text('واحد '+u['number'].toString()+' | '+(u['resident']??'').toString()+' | شارژ '+money(n(u['charge']))+' | پرداخت '+money(n(u['paid'])),style:pw.TextStyle(font:font,fontSize:9))),
    pw.Divider(),pw.Text('قبوض و اسناد',style:pw.TextStyle(font:font,fontSize:14)),
    ...bills.map((v)=>pw.Text((v['title']??'سند').toString()+' | '+billMoney(v)+' | '+dateOf(v['timestamp'])+' | '+((v['paid']==true)?'تسویه شده':'تسویه نشده')+(((v['description']??'').toString().isNotEmpty)?' | '+(v['description']??'').toString():''),style:pw.TextStyle(font:font,fontSize:9))),
    pw.Text('این PDF گزارش خواندنی است. برای بازیابی اطلاعات از فایل JSON استفاده کنید.',style:pw.TextStyle(font:font,fontSize:9))
   ]))]));final bytes=await doc.save();final action=await showDialog<String>(context:context,builder:(c)=>Directionality(textDirection:TextDirection.rtl,child:AlertDialog(title:const Text('خروجی گزارش PDF'),content:const Text('گزارش را چگونه دریافت می‌کنید؟'),actions:[TextButton(onPressed:()=>Navigator.pop(c,'share'),child:const Text('ارسال / اشتراک‌گذاری')),FilledButton(onPressed:()=>Navigator.pop(c,'save'),child:const Text('ذخیره روی گوشی'))])));if(action=='share'){await Printing.sharePdf(bytes:bytes,filename:'ham-sakhteman-report.pdf');}else if(action=='save'){final path=await FilePicker.platform.saveFile(dialogTitle:'ذخیره گزارش PDF',fileName:'ham-sakhteman-report.pdf',type:FileType.custom,allowedExtensions:['pdf'],bytes:bytes);if(path!=null)toast('گزارش PDF ذخیره شد.');}
  }catch(e){toast('ساخت PDF انجام نشد: '+e.toString());}
 }
 Future<void> backupJson()async{try{final data={'app':'ham-sakhteman','backupVersion':3,'createdAt':DateTime.now().toIso8601String(),'activeBuildingId':activeBuildingId,'buildings':buildings,'units':units,'entries':entries,'bills':bills};final dir=await getTemporaryDirectory();final file=File(dir.path+'/ham-sakhteman-data-'+DateTime.now().millisecondsSinceEpoch.toString()+'.json');await file.writeAsString(const JsonEncoder.withIndent('  ').convert(data),flush:true);await Share.shareXFiles([XFile(file.path,mimeType:'application/json')],text:'نسخه قابل بازیابی اطلاعات هم‌ساختمان');}catch(e){toast('خروجی اطلاعات انجام نشد: '+e.toString());}}
 
 Future<void> restore()async{
  try{final pick=await FilePicker.platform.pickFiles(type:FileType.custom,allowedExtensions:['json'],withData:true);if(pick==null)return;final bytes=pick.files.single.bytes;if(bytes==null){toast('خواندن فایل انتخاب‌شده ممکن نیست.');return;}final decoded=jsonDecode(utf8.decode(bytes)) as Map<String,dynamic>;if(decoded['app']!='ham-sakhteman'||(decoded['buildings'] is! List&&(decoded['units'] is! List||decoded['entries'] is! List))){toast('این فایل، پشتیبان معتبر هم‌ساختمان نیست.');return;}
   final ok=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(title:const Text('بازیابی پشتیبان'),content:const Text('اطلاعات فعلی با اطلاعات داخل فایل جایگزین می‌شود. قبل از ادامه از اطلاعات فعلی پشتیبان بگیرید.'),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('انصراف')),FilledButton(onPressed:()=>Navigator.pop(c,true),child:const Text('بازیابی اطلاعات'))]));if(ok!=true)return;
   if(decoded['buildings'] is List){buildings=List<Map<String,dynamic>>.from((decoded['buildings'] as List).map((e)=>Map<String,dynamic>.from(e)));activeBuildingId=(decoded['activeBuildingId']??(buildings.isNotEmpty?buildings.first['id']:'building_default')).toString();if(buildings.isEmpty){buildings=[{'id':'building_default','name':'ساختمان من','units':<dynamic>[],'entries':<dynamic>[],'bills':<dynamic>[]}];activeBuildingId='building_default';}_activateBuilding();}else{units=List<Map<String,dynamic>>.from((decoded['units'] as List).map((e)=>Map<String,dynamic>.from(e)));entries=List<Map<String,dynamic>>.from((decoded['entries'] as List).map((e)=>Map<String,dynamic>.from(e)));bills=decoded['bills'] is List?List<Map<String,dynamic>>.from((decoded['bills'] as List).map((e)=>Map<String,dynamic>.from(e))):[];buildings=[{'id':'building_default','name':'ساختمان من','units':units,'entries':entries,'bills':bills}];activeBuildingId='building_default';}await save();if(mounted){setState(()=>tab=0);toast('اطلاعات با موفقیت بازیابی شد.');}
  }catch(e){toast('بازیابی انجام نشد؛ فایل را بررسی کنید. ('+e.toString()+')');}
 }
 Widget appDrawer(){
   return Drawer(
    width:310,
    child:SafeArea(
     child:Column(children:[
      Container(
       width:double.infinity,
       padding:const EdgeInsets.all(20),
       decoration:const BoxDecoration(gradient:LinearGradient(colors:[Color(0xFF1D4ED8),Color(0xFF7C3AED)])),
       child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const Icon(Icons.apartment,color:Colors.white,size:32),const SizedBox(height:8),const Text('هم‌ساختمان',style:TextStyle(color:Colors.white,fontWeight:FontWeight.bold,fontSize:20)),Text('ساختمان فعال: '+buildingName,style:const TextStyle(color:Colors.white70)),const SizedBox(height:8),Wrap(spacing:4,children:[TextButton.icon(onPressed:()=>buildingDialog(),icon:const Icon(Icons.add,color:Colors.white),label:const Text('ساختمان جدید',style:TextStyle(color:Colors.white))),TextButton.icon(onPressed:()=>buildingDialog(id:activeBuildingId),icon:const Icon(Icons.edit,color:Colors.white),label:const Text('تغییر نام',style:TextStyle(color:Colors.white)))])]),
      ),
      Expanded(
       child:ListView(
        padding:const EdgeInsets.symmetric(vertical:8),
        children:[
         ExpansionTile(initiallyExpanded:true,leading:const Icon(Icons.dashboard_outlined,color:blue),title:const Text('صفحه اصلی'),children:[drawerItem('نمای کلی ساختمان',0,Icons.home_outlined)]),
         ExpansionTile(leading:const Icon(Icons.domain_add,color:blue),title:const Text('مدیریت ساختمان‌ها'),children:[...buildings.map((b)=>ListTile(dense:true,leading:Icon((b['id']??'').toString()==activeBuildingId?Icons.radio_button_checked:Icons.radio_button_unchecked,color:blue),title:Text((b['name']??'ساختمان').toString()),onTap:(){Navigator.pop(context);switchBuilding((b['id']??'').toString());},trailing:PopupMenuButton<String>(onSelected:(v){if(v=='edit')buildingDialog(id:(b['id']??'').toString());if(v=='delete')deleteBuilding((b['id']??'').toString());},itemBuilder:(c)=>const[PopupMenuItem(value:'edit',child:Text('ویرایش نام')),PopupMenuItem(value:'delete',child:Text('حذف ساختمان'))]))),ListTile(leading:const Icon(Icons.add,color:green),title:const Text('ثبت ساختمان جدید'),onTap:(){Navigator.pop(context);buildingDialog();})]),
         ExpansionTile(leading:const Icon(Icons.apartment,color:blue),title:const Text('ساختمان من'),children:[
          drawerItem('واحدها و ساکنان',1,Icons.people_outline),
          drawerItem('شارژ ماهانه واحدها',1,Icons.price_change),
          drawerItem('امکانات و مشخصات ساختمان',4,Icons.settings_outlined),
         ]),
         ExpansionTile(leading:const Icon(Icons.account_balance_wallet_outlined,color:blue),title:const Text('مالی'),children:[
          drawerItem('صندوق و گردش مالی',2,Icons.wallet),
          drawerItem('بیلان و گزارش مالی',3,Icons.assessment_outlined),
          drawerItem('صدور قبض یا شارژ',5,Icons.receipt_long),drawerItem('ثبت دریافت یا هزینه',2,Icons.add_card),
          drawerItem('پشتیبان‌گیری و بازیابی',4,Icons.backup),
         ]),
         ExpansionTile(leading:const Icon(Icons.receipt_long_outlined,color:blue),title:const Text('قبوض'),children:[
          drawerItem('فهرست قبوض',5,Icons.receipt_long),
          drawerItem('ثبت قبض جدید',5,Icons.add_circle_outline),
         ]),
        ],
       ),
      ),
     ]),
    ),
   );
  }
 Widget drawerItem(String label,int page,IconData icon)=>ListTile(dense:true,leading:Icon(icon,size:20),title:Text(label,style:const TextStyle(fontSize:13)),onTap:(){Navigator.pop(context);if(label=='ثبت دریافت یا هزینه'){setState(()=>tab=2);Future.delayed(const Duration(milliseconds:180),entryDialog);}else if(label=='ثبت قبض جدید'||label=='صدور قبض یا شارژ'){issueHub();}else setState(()=>tab=page);});

 Widget billPage()=>ListView(padding:const EdgeInsets.all(16),children:[
  Row(children:[Expanded(child:header('قبوض و شارژهای صادرشده')),IconButton(onPressed:issueHub,icon:const Icon(Icons.add_circle,color:blue,size:30))]),
  Card(color:Colors.white,elevation:0,child:Padding(padding:const EdgeInsets.all(16),child:Text('تعداد اسناد: ${bills.length}  •  جمع مبالغ: '+money(bills.fold(0,(s,b)=>s+n(b['amount'])))+' تومان'))),
  if(bills.isEmpty)const Card(color:Colors.white,child:Padding(padding:EdgeInsets.all(20),child:Text('هنوز قبض یا شارژی صادر نشده است.'))),
  ...bills.asMap().entries.toList().reversed.map((x){
   final b=x.value;final isCharge=b['type']=='charge';final desc=(b['description']??'').toString();
   return Card(color:Colors.white,elevation:0,child:ListTile(
    leading:CircleAvatar(backgroundColor:(isCharge?green:blue).withOpacity(.12),child:Icon(isCharge?Icons.price_change:Icons.receipt_long,color:isCharge?green:blue)),
    title:Text((b['title']??(isCharge?'شارژ':'قبض')).toString()),
    subtitle:Text((isCharge?'شارژ':'قبض')+' • '+dateOf(b['timestamp'])+' • '+((b['paid']==true)?'تسویه شده':'تسویه نشده')+(desc.isNotEmpty?'\\n'+desc:''),maxLines:3,overflow:TextOverflow.ellipsis),
    isThreeLine:desc.isNotEmpty,
    trailing:PopupMenuButton<String>(onSelected:(v){if(v=='edit')billEdit(x.key);if(v=='delete')billDelete(x.key);if(v=='status')billToggle(x.key);},itemBuilder:(c)=>[
     const PopupMenuItem(value:'edit',child:Text('ویرایش سند')),
     const PopupMenuItem(value:'delete',child:Text('حذف سند')),
     PopupMenuItem(value:'status',child:Text(b['paid']==true?'لغو تسویه':'ثبت تسویه'))
    ],child:Column(mainAxisAlignment:MainAxisAlignment.center,crossAxisAlignment:CrossAxisAlignment.end,children:[Text(billMoney(b),style:const TextStyle(fontWeight:FontWeight.bold,color:ink)),const Icon(Icons.more_vert,size:18)])),
    onTap:()=>billToggle(x.key),
   ));
  })
 ]);
 Future<void> issueHub()async{
  final choice=await showModalBottomSheet<String>(context:context,builder:(c)=>Directionality(textDirection:TextDirection.rtl,child:SafeArea(child:Column(mainAxisSize:MainAxisSize.min,children:[
   ListTile(leading:const Icon(Icons.receipt_long,color:blue),title:const Text('صدور قبض'),subtitle:const Text('ثبت سند بدهکار یا بستانکار'),onTap:()=>Navigator.pop(c,'bill')),
   ListTile(leading:const Icon(Icons.price_change,color:green),title:const Text('صدور شارژ'),subtitle:const Text('صدور صورتحساب برای واحدها'),onTap:()=>Navigator.pop(c,'charge'))
  ]))));
  if(choice=='bill')billDialog();if(choice=='charge')chargeDialog();
 }
 Future<void> billDialog()async{
  final title=ctrl(''),description=ctrl(''),amount=ctrl(''),dateC=ctrl(jalaliText(DateTime.now()));
  String kind='expense',currency='toman';XFile? photo;
  await showDialog(context:context,builder:(c)=>StatefulBuilder(builder:(c,refresh)=>Directionality(textDirection:TextDirection.rtl,child:AlertDialog(
   title:const Text('صدور قبض بدهکار / بستانکار'),
   content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
    field(title,'عنوان قبض'),
    field(description,'توضیحات'),
    field(dateC,'تاریخ صدور شمسی (مثلاً ۱۴۰۵/۱۰/۱۱)'),
    field(amount,'مبلغ',type:TextInputType.number),
    DropdownButtonFormField<String>(value:currency,decoration:const InputDecoration(labelText:'واحد پول',border:OutlineInputBorder()),items:const[DropdownMenuItem(value:'toman',child:Text('تومان')),DropdownMenuItem(value:'rial',child:Text('ریال'))],onChanged:(v){refresh((){final next=v??'toman';final current=amountToToman(amount.text,currency);amount.text=next=='rial'?(current*10).toString():current.toString();currency=next;});}),
    const SizedBox(height:8),
    DropdownButtonFormField<String>(value:kind,decoration:const InputDecoration(labelText:'نوع سند',border:OutlineInputBorder()),items:const[DropdownMenuItem(value:'expense',child:Text('بدهکار ساختمان (هزینه)')),DropdownMenuItem(value:'income',child:Text('بستانکار ساختمان (درآمد)'))],onChanged:(v)=>refresh(()=>kind=v??'expense')),
    Wrap(spacing:4,children:[
     TextButton.icon(onPressed:()async{final x=await ImagePicker().pickImage(source:ImageSource.camera,imageQuality:82);if(x!=null)refresh(()=>photo=x);},icon:const Icon(Icons.camera_alt),label:const Text('دوربین')),
     TextButton.icon(onPressed:()async{final x=await ImagePicker().pickImage(source:ImageSource.gallery,imageQuality:82);if(x!=null)refresh(()=>photo=x);},icon:const Icon(Icons.photo_library),label:const Text('گالری'))
    ])
   ])),
   actions:[
    TextButton(onPressed:()=>Navigator.pop(c),child:const Text('انصراف')),
    FilledButton(onPressed:()async{
     final selectedDate=parseJalaliDate(dateC.text);final value=amountToToman(amount.text,currency);
     if(title.text.trim().isEmpty||value<=0||selectedDate==null){toast('عنوان، تاریخ شمسی معتبر و مبلغ را وارد کنید.');return;}
     String? receiptPath;
     if(photo!=null){final dir=await getApplicationDocumentsDirectory();final folder=Directory(dir.path+'/receipts');await folder.create(recursive:true);final ext=photo!.name.contains('.')?photo!.name.split('.').last:'jpg';receiptPath=(await File(photo!.path).copy(folder.path+'/receipt_'+DateTime.now().microsecondsSinceEpoch.toString()+'.'+ext)).path;}
     final id=DateTime.now().microsecondsSinceEpoch.toString();
     bills.add({'id':id,'title':title.text.trim(),'description':description.text.trim(),'amount':value,'currency':currency,'kind':kind,'timestamp':selectedDate.millisecondsSinceEpoch,'paid':false,'receiptPath':receiptPath??''});
     await save();if(mounted)setState(()=>tab=5);if(c.mounted)Navigator.pop(c);
    },child:const Text('صدور سند'))
   ]
  ))));
  title.dispose();description.dispose();amount.dispose();dateC.dispose();
 }
 Future<void> chargeDialog()async{
  final amount=ctrl(units.isEmpty?'0':n(units.first['charge']).toString()),period=ctrl(jalaliText(DateTime.now()).substring(0,7)),description=ctrl(''),dateC=ctrl(jalaliText(DateTime.now()));
  String currency='toman';
  await showDialog(context:context,builder:(c)=>StatefulBuilder(builder:(c,refresh)=>Directionality(textDirection:TextDirection.rtl,child:AlertDialog(
   title:const Text('صدور شارژ واحدها'),
   content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
    field(period,'دوره شارژ (سال/ماه شمسی)'),
    field(dateC,'تاریخ صدور شمسی'),
    field(description,'توضیحات'),
    field(amount,'مبلغ شارژ هر واحد',type:TextInputType.number),
    DropdownButtonFormField<String>(value:currency,decoration:const InputDecoration(labelText:'واحد پول',border:OutlineInputBorder()),items:const[DropdownMenuItem(value:'toman',child:Text('تومان')),DropdownMenuItem(value:'rial',child:Text('ریال'))],onChanged:(v)=>refresh(()=>currency=v??'toman')),
    const Text('برای هر واحد یک صورتحساب پرداخت‌نشده ایجاد می‌شود.',style:TextStyle(fontSize:12,color:Colors.black54))
   ])),
   actions:[
    TextButton(onPressed:()=>Navigator.pop(c),child:const Text('انصراف')),
    FilledButton(onPressed:()async{
     final selectedDate=parseJalaliDate(dateC.text);final value=amountToToman(amount.text,currency);
      if(value<=0||units.isEmpty||selectedDate==null||!RegExp(r'^\d{4}/\d{2}$').hasMatch(normalizeDigits(period.text.trim()))){toast('دوره، تاریخ شمسی و مبلغ را درست وارد کنید.');return;}
     chargeBillsIssued=true;
     for(final u in units){
      u['charge']=value;
      final id=DateTime.now().microsecondsSinceEpoch.toString()+'_'+u['number'].toString();
      bills.add({'id':id,'title':'شارژ واحد '+u['number'].toString()+' - '+normalizeDigits(period.text.trim()),'description':description.text.trim(),'amount':value,'currency':currency,'kind':'income','type':'charge','unitNumber':u['number'],'timestamp':selectedDate.millisecondsSinceEpoch,'paid':false,'receiptPath':''});
     }
     await save();if(mounted)setState(()=>tab=5);if(c.mounted)Navigator.pop(c);toast('صورتحساب شارژ برای '+units.length.toString()+' واحد صادر شد.');
    },child:const Text('صدور شارژ'))
   ]
  ))));
  amount.dispose();period.dispose();description.dispose();dateC.dispose();
 }
 Future<void> billEdit(int i)async{
  final b=bills[i];final title=ctrl((b['title']??'').toString()),description=ctrl((b['description']??'').toString()),amount=ctrl((b['currency']??'toman')=='rial'?(n(b['amount'])*10).toString():n(b['amount']).toString()),dateC=ctrl(jalaliText(DateTime.fromMillisecondsSinceEpoch(n(b['timestamp']))));
  String currency=(b['currency']??'toman').toString();
  await showDialog(context:context,builder:(c)=>StatefulBuilder(builder:(c,refresh)=>Directionality(textDirection:TextDirection.rtl,child:AlertDialog(
   title:const Text('ویرایش قبض / شارژ'),
   content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
    field(title,'عنوان سند'),field(description,'توضیحات'),field(dateC,'تاریخ صدور شمسی'),field(amount,'مبلغ',type:TextInputType.number),
    DropdownButtonFormField<String>(value:currency,decoration:const InputDecoration(labelText:'واحد پول',border:OutlineInputBorder()),items:const[DropdownMenuItem(value:'toman',child:Text('تومان')),DropdownMenuItem(value:'rial',child:Text('ریال'))],onChanged:(v){refresh((){final next=v??'toman';final current=amountToToman(amount.text,currency);amount.text=next=='rial'?(current*10).toString():current.toString();currency=next;});})
   ])),
   actions:[
    TextButton(onPressed:()=>Navigator.pop(c),child:const Text('انصراف')),
    FilledButton(onPressed:()async{
     final selectedDate=parseJalaliDate(dateC.text);final oldAmount=n(b['amount']);final nextAmount=amountToToman(amount.text,currency);
     if(title.text.trim().isEmpty||nextAmount<=0||selectedDate==null){toast('عنوان، تاریخ شمسی و مبلغ معتبر وارد کنید.');return;}
     final id=(b['id']??'').toString();b['title']=title.text.trim();b['description']=description.text.trim();b['amount']=nextAmount;b['currency']=currency;b['timestamp']=selectedDate.millisecondsSinceEpoch;
     final linked=entries.where((e)=>e['source']=='bill'&&(e['billId']??'').toString()==id).toList();
     if(linked.isNotEmpty){final e=linked.first;e['amount']=nextAmount;e['title']=(b['kind']=='income'?'دریافت ':'پرداخت ')+title.text.trim();e['timestamp']=selectedDate.millisecondsSinceEpoch;}
     if(b['type']=='charge'){final unit=units.where((u)=>n(u['number'])==n(b['unitNumber'])).toList();if(unit.isNotEmpty){unit.first['charge']=nextAmount;if(b['paid']==true)unit.first['paid']=(n(unit.first['paid'])+nextAmount-oldAmount).clamp(0,1<<60);}}
     await save();if(mounted)setState((){});if(c.mounted)Navigator.pop(c);
    },child:const Text('ذخیره تغییرات'))
   ]
  ))));
  title.dispose();description.dispose();amount.dispose();dateC.dispose();
 }
 Future<void> billToggle(int i)async{
  final b=bills[i];final was=b['paid']==true;final id=(b['id']??b['timestamp']).toString();final kind=(b['kind']??'expense').toString();
  if(!was){b['paid']=true;b['paidAt']=DateTime.now().millisecondsSinceEpoch;entries.add({'title':(kind=='income'?'دریافت ':'پرداخت ')+(b['title']??'').toString(),'amount':n(b['amount']),'kind':kind,'timestamp':DateTime.now().millisecondsSinceEpoch,'source':'bill','billId':id,'receiptPath':b['receiptPath']??''});if(b['type']=='charge'){final unit=units.where((u)=>n(u['number'])==n(b['unitNumber'])).toList();if(unit.isNotEmpty)unit.first['paid']=n(unit.first['paid'])+n(b['amount']);}}
  else{b['paid']=false;entries.removeWhere((e)=>e['source']=='bill'&&(e['billId']??'').toString()==id);if(b['type']=='charge'){final unit=units.where((u)=>n(u['number'])==n(b['unitNumber'])).toList();if(unit.isNotEmpty)unit.first['paid']=(n(unit.first['paid'])-n(b['amount'])).clamp(0,1<<60);}}
  await save();if(mounted)setState((){});
 }
 Future<void> billDelete(int i)async{
  final ok=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(title:const Text('حذف قبض / شارژ'),content:const Text('این سند حذف شود؟ در صورت تسویه، اثر مالی آن نیز از صندوق و حساب واحد حذف می‌شود.'),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('انصراف')),FilledButton(onPressed:()=>Navigator.pop(c,true),child:const Text('حذف'))]));
  if(ok==true){final b=bills[i];final id=(b['id']??'').toString();entries.removeWhere((e)=>e['source']=='bill'&&(e['billId']??'').toString()==id);if(b['type']=='charge'&&b['paid']==true){final unit=units.where((u)=>n(u['number'])==n(b['unitNumber'])).toList();if(unit.isNotEmpty)unit.first['paid']=(n(unit.first['paid'])-n(b['amount'])).clamp(0,1<<60);}bills.removeAt(i);await save();if(mounted)setState((){});}
 }
 Widget morePage()=>ListView(padding:const EdgeInsets.all(16),children:[
  header('امکانات و پشتیبان‌گیری'),tile('تهیه گزارش و پشتیبان PDF','گزارش مالی، گردش صندوق و وضعیت واحدها',Icons.picture_as_pdf,backup),tile('خروجی کامل قابل بازیابی','فایل داده JSON برای بازیابی در برنامه',Icons.data_object,backupJson),tile('بازیابی نسخه پشتیبان','بازگرداندن اطلاعات از فایل JSON',Icons.restore,restore),tile('تعیین شارژ همه واحدها','ویرایش گروهی مبلغ شارژ',Icons.price_change,bulkDialog),tile('ثبت دریافت یا پرداخت','افزودن مورد جدید به صندوق',Icons.post_add,entryDialog),tile('مشاهده واحدها','ویرایش اطلاعات و ثبت دریافت شارژ',Icons.apartment,()=>setState(()=>tab=1)),
  const Card(color:Colors.white,child:Padding(padding:EdgeInsets.all(16),child:Text('نسخه فعلی اطلاعات را روی همین گوشی نگه می‌دارد. پشتیبان‌گیری یک فایل JSON قابل نگهداری و انتقال می‌سازد. همگام‌سازی چند گوشی، ورود ساکنان، پیامک و درگاه پرداخت آنلاین هنوز به راه‌اندازی سرور و اتصال سرویس‌های مربوط نیاز دارد.')))
 ]);
}
).hasMatch(normalizeDigits(period.text.trim()))){toast('دوره، تاریخ شمسی و مبلغ را درست وارد کنید.');return;}
     chargeBillsIssued=true;
     for(final u in units){
      u['charge']=value;
      final id=DateTime.now().microsecondsSinceEpoch.toString()+'_'+u['number'].toString();
      bills.add({'id':id,'title':'شارژ واحد '+u['number'].toString()+' - '+normalizeDigits(period.text.trim()),'description':description.text.trim(),'amount':value,'currency':currency,'kind':'income','type':'charge','unitNumber':u['number'],'timestamp':selectedDate.millisecondsSinceEpoch,'paid':false,'receiptPath':''});
     }
     await save();if(mounted)setState(()=>tab=5);if(c.mounted)Navigator.pop(c);toast('صورتحساب شارژ برای '+units.length.toString()+' واحد صادر شد.');
    },child:const Text('صدور شارژ'))
   ]
  ))));
  amount.dispose();period.dispose();description.dispose();dateC.dispose();
 }
 Future<void> billEdit(int i)async{
  final b=bills[i];final title=ctrl((b['title']??'').toString()),description=ctrl((b['description']??'').toString()),amount=ctrl((b['currency']??'toman')=='rial'?(n(b['amount'])*10).toString():n(b['amount']).toString()),dateC=ctrl(jalaliText(DateTime.fromMillisecondsSinceEpoch(n(b['timestamp']))));
  String currency=(b['currency']??'toman').toString();
  await showDialog(context:context,builder:(c)=>StatefulBuilder(builder:(c,refresh)=>Directionality(textDirection:TextDirection.rtl,child:AlertDialog(
   title:const Text('ویرایش قبض / شارژ'),
   content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
    field(title,'عنوان سند'),field(description,'توضیحات'),field(dateC,'تاریخ صدور شمسی'),field(amount,'مبلغ',type:TextInputType.number),
    DropdownButtonFormField<String>(value:currency,decoration:const InputDecoration(labelText:'واحد پول',border:OutlineInputBorder()),items:const[DropdownMenuItem(value:'toman',child:Text('تومان')),DropdownMenuItem(value:'rial',child:Text('ریال'))],onChanged:(v){refresh((){final next=v??'toman';final current=amountToToman(amount.text,currency);amount.text=next=='rial'?(current*10).toString():current.toString();currency=next;});})
   ])),
   actions:[
    TextButton(onPressed:()=>Navigator.pop(c),child:const Text('انصراف')),
    FilledButton(onPressed:()async{
     final selectedDate=parseJalaliDate(dateC.text);final oldAmount=n(b['amount']);final nextAmount=amountToToman(amount.text,currency);
     if(title.text.trim().isEmpty||nextAmount<=0||selectedDate==null){toast('عنوان، تاریخ شمسی و مبلغ معتبر وارد کنید.');return;}
     final id=(b['id']??'').toString();b['title']=title.text.trim();b['description']=description.text.trim();b['amount']=nextAmount;b['currency']=currency;b['timestamp']=selectedDate.millisecondsSinceEpoch;
     final linked=entries.where((e)=>e['source']=='bill'&&(e['billId']??'').toString()==id).toList();
     if(linked.isNotEmpty){final e=linked.first;e['amount']=nextAmount;e['title']=(b['kind']=='income'?'دریافت ':'پرداخت ')+title.text.trim();e['timestamp']=selectedDate.millisecondsSinceEpoch;}
     if(b['type']=='charge'){final unit=units.where((u)=>n(u['number'])==n(b['unitNumber'])).toList();if(unit.isNotEmpty){unit.first['charge']=nextAmount;if(b['paid']==true)unit.first['paid']=(n(unit.first['paid'])+nextAmount-oldAmount).clamp(0,1<<60);}}
     await save();if(mounted)setState((){});if(c.mounted)Navigator.pop(c);
    },child:const Text('ذخیره تغییرات'))
   ]
  ))));
  title.dispose();description.dispose();amount.dispose();dateC.dispose();
 }
 Future<void> billToggle(int i)async{
  final b=bills[i];final was=b['paid']==true;final id=(b['id']??b['timestamp']).toString();final kind=(b['kind']??'expense').toString();
  if(!was){b['paid']=true;b['paidAt']=DateTime.now().millisecondsSinceEpoch;entries.add({'title':(kind=='income'?'دریافت ':'پرداخت ')+(b['title']??'').toString(),'amount':n(b['amount']),'kind':kind,'timestamp':DateTime.now().millisecondsSinceEpoch,'source':'bill','billId':id,'receiptPath':b['receiptPath']??''});if(b['type']=='charge'){final unit=units.where((u)=>n(u['number'])==n(b['unitNumber'])).toList();if(unit.isNotEmpty)unit.first['paid']=n(unit.first['paid'])+n(b['amount']);}}
  else{b['paid']=false;entries.removeWhere((e)=>e['source']=='bill'&&(e['billId']??'').toString()==id);if(b['type']=='charge'){final unit=units.where((u)=>n(u['number'])==n(b['unitNumber'])).toList();if(unit.isNotEmpty)unit.first['paid']=(n(unit.first['paid'])-n(b['amount'])).clamp(0,1<<60);}}
  await save();if(mounted)setState((){});
 }
 Future<void> billDelete(int i)async{
  final ok=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(title:const Text('حذف قبض / شارژ'),content:const Text('این سند حذف شود؟ در صورت تسویه، اثر مالی آن نیز از صندوق و حساب واحد حذف می‌شود.'),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('انصراف')),FilledButton(onPressed:()=>Navigator.pop(c,true),child:const Text('حذف'))]));
  if(ok==true){final b=bills[i];final id=(b['id']??'').toString();entries.removeWhere((e)=>e['source']=='bill'&&(e['billId']??'').toString()==id);if(b['type']=='charge'&&b['paid']==true){final unit=units.where((u)=>n(u['number'])==n(b['unitNumber'])).toList();if(unit.isNotEmpty)unit.first['paid']=(n(unit.first['paid'])-n(b['amount'])).clamp(0,1<<60);}bills.removeAt(i);await save();if(mounted)setState((){});}
 }
 Widget morePage()=>ListView(padding:const EdgeInsets.all(16),children:[
  header('امکانات و پشتیبان‌گیری'),tile('تهیه گزارش و پشتیبان PDF','گزارش مالی، گردش صندوق و وضعیت واحدها',Icons.picture_as_pdf,backup),tile('خروجی کامل قابل بازیابی','فایل داده JSON برای بازیابی در برنامه',Icons.data_object,backupJson),tile('بازیابی نسخه پشتیبان','بازگرداندن اطلاعات از فایل JSON',Icons.restore,restore),tile('تعیین شارژ همه واحدها','ویرایش گروهی مبلغ شارژ',Icons.price_change,bulkDialog),tile('ثبت دریافت یا پرداخت','افزودن مورد جدید به صندوق',Icons.post_add,entryDialog),tile('مشاهده واحدها','ویرایش اطلاعات و ثبت دریافت شارژ',Icons.apartment,()=>setState(()=>tab=1)),
  const Card(color:Colors.white,child:Padding(padding:EdgeInsets.all(16),child:Text('نسخه فعلی اطلاعات را روی همین گوشی نگه می‌دارد. پشتیبان‌گیری یک فایل JSON قابل نگهداری و انتقال می‌سازد. همگام‌سازی چند گوشی، ورود ساکنان، پیامک و درگاه پرداخت آنلاین هنوز به راه‌اندازی سرور و اتصال سرویس‌های مربوط نیاز دارد.')))
 ]);
}
