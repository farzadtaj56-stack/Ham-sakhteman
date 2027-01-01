
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

const blue = Color(0xFF3157D5), ink = Color(0xFF172554), green = Color(0xFF059669);
void main() => runApp(const App());
class App extends StatelessWidget {
 const App({super.key});
 @override Widget build(BuildContext context) => MaterialApp(debugShowCheckedModeBanner:false,title:'هم‌ساختمان',theme:ThemeData(useMaterial3:true,colorScheme:ColorScheme.fromSeed(seedColor:blue),scaffoldBackgroundColor:const Color(0xFFF3F6FC)),home:const Manager());
}
class Manager extends StatefulWidget { const Manager({super.key}); @override State<Manager> createState()=>_ManagerState(); }
class _ManagerState extends State<Manager> {
 int tab=0; bool loading=true;
 List<Map<String,dynamic>> units=[]; List<Map<String,dynamic>> entries=[];
 @override void initState(){super.initState();load();}
 Future<void> load() async {
  final p=await SharedPreferences.getInstance(); final a=p.getString('units_v2'),b=p.getString('entries_v2');
  units=a==null?List.generate(12,(i)=>{'number':i+1,'owner':'','resident':'','phone':'','charge':1200000,'paid':0}):List<Map<String,dynamic>>.from((jsonDecode(a) as List).map((e)=>Map<String,dynamic>.from(e)));
  entries=b==null?[]:List<Map<String,dynamic>>.from((jsonDecode(b) as List).map((e)=>Map<String,dynamic>.from(e)));
  if(mounted)setState(()=>loading=false);
 }
 Future<void> save() async {final p=await SharedPreferences.getInstance();await p.setString('units_v2',jsonEncode(units));await p.setString('entries_v2',jsonEncode(entries));}
 int numOf(dynamic x)=>(x as num).toInt();
 int get debt=>units.fold(0,(s,u)=>s+((numOf(u['charge'])-numOf(u['paid'])).clamp(0,1<<60)));
 int get paid=>units.fold(0,(s,u)=>s+numOf(u['paid']));
 int get costs=>entries.where((e)=>e['kind']=='expense').fold(0,(s,e)=>s+numOf(e['amount']));
 int get incomes=>entries.where((e)=>e['kind']=='income').fold(0,(s,e)=>s+numOf(e['amount']));
 String money(int n)=>n.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'),(m)=>m[1]!+',');
 @override Widget build(BuildContext context){
  final pages=[home(),unitPage(),financePage(),morePage()];
  return Directionality(textDirection:TextDirection.rtl,child:Scaffold(appBar:AppBar(backgroundColor:Colors.white,title:const Row(children:[Icon(Icons.apartment,color:blue),SizedBox(width:8),Text('هم‌ساختمان',style:TextStyle(color:ink,fontWeight:FontWeight.bold))])),body:loading?const Center(child:CircularProgressIndicator()):SafeArea(child:pages[tab]),bottomNavigationBar:NavigationBar(selectedIndex:tab,onDestinationSelected:(v)=>setState(()=>tab=v),destinations:const[NavigationDestination(icon:Icon(Icons.home_outlined),label:'خانه'),NavigationDestination(icon:Icon(Icons.people_outline),label:'واحدها'),NavigationDestination(icon:Icon(Icons.account_balance_wallet_outlined),label:'مالی'),NavigationDestination(icon:Icon(Icons.grid_view),label:'بیشتر')])));
 }
 Widget stat(String t,int v,Color c)=>Expanded(child:Card(color:Colors.white,elevation:0,child:Padding(padding:const EdgeInsets.all(14),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Icon(Icons.account_balance_wallet,color:c),Text(t,style:const TextStyle(fontSize:12)),Text(money(v),style:const TextStyle(fontWeight:FontWeight.bold,fontSize:18,color:ink)),const Text('تومان')]))));
 Widget tile(String t,String s,IconData i,VoidCallback f)=>Card(color:Colors.white,elevation:0,child:ListTile(leading:Icon(i,color:blue),title:Text(t,style:const TextStyle(fontWeight:FontWeight.bold)),subtitle:Text(s),trailing:const Icon(Icons.chevron_left),onTap:f));
 Widget home()=>ListView(padding:const EdgeInsets.all(16),children:[
  Container(padding:const EdgeInsets.all(22),decoration:BoxDecoration(gradient:const LinearGradient(colors:[Color(0xFF1D4ED8),Color(0xFF7C3AED)]),borderRadius:BorderRadius.circular(22)),child:const Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('پنل مدیریت ساختمان',style:TextStyle(color:Colors.white70)),SizedBox(height:8),Text('ساختمان هم‌ساختمان',style:TextStyle(color:Colors.white,fontSize:23,fontWeight:FontWeight.bold)),Text('۱۲ واحد • ۴ طبقه',style:TextStyle(color:Colors.white))])),
  const SizedBox(height:14),Row(children:[stat('بدهی واحدها',debt,Colors.deepOrange),stat('پرداخت واحدها',paid,green)]),Row(children:[stat('درآمد ثبت‌شده',incomes,blue),stat('هزینه ثبت‌شده',costs,Colors.purple)]),
  const SizedBox(height:12),tile('ویرایش واحدها','مالک، ساکن، تلفن، شارژ و پرداخت',Icons.edit,()=>setState(()=>tab=1)),tile('ثبت درآمد یا هزینه','افزودن تراکنش به دفتر مالی',Icons.add_card,entryDialog),tile('تعیین شارژ همه واحدها','ویرایش گروهی مبلغ شارژ',Icons.receipt_long,bulkDialog),
  const Padding(padding:EdgeInsets.all(12),child:Text('اطلاعات فعلاً فقط روی همین گوشی ذخیره می‌شود و با گوشی ساکنان همگام نیست.',style:TextStyle(color:Colors.black54,fontSize:12)))
 ]);
 Widget unitPage()=>ListView(padding:const EdgeInsets.all(16),children:[
  Row(children:[const Expanded(child:Text('واحدهای ساختمان',style:TextStyle(fontSize:20,fontWeight:FontWeight.bold,color:ink))),IconButton(onPressed:bulkDialog,icon:const Icon(Icons.price_change,color:blue))]),
  const Text('برای ویرایش، واحد موردنظر را انتخاب کنید.'),
  ...units.asMap().entries.map((x){final u=x.value;final d=(numOf(u['charge'])-numOf(u['paid'])).clamp(0,1<<60);final resident=(u['resident'] as String);return Card(color:Colors.white,elevation:0,child:ListTile(leading:CircleAvatar(child:Text(u['number'].toString())),title:Text('واحد '+u['number'].toString()+' • '+(resident.isEmpty?'بدون نام ساکن':resident)),subtitle:Text('شارژ: '+money(numOf(u['charge']))+' | پرداخت: '+money(numOf(u['paid']))+' تومان\n'+(d>0?'بدهی: '+money(d):'تسویه شده')),isThreeLine:true,trailing:const Icon(Icons.edit,color:blue),onTap:()=>unitDialog(x.key)));}),
  OutlinedButton.icon(onPressed:addUnit,icon:const Icon(Icons.add),label:const Text('افزودن واحد'))
 ]);
 TextEditingController fieldController(String value)=>TextEditingController(text:value);
 Widget field(TextEditingController c,String label,{TextInputType type=TextInputType.text})=>Padding(padding:const EdgeInsets.only(bottom:10),child:TextField(controller:c,keyboardType:type,decoration:InputDecoration(labelText:label,border:const OutlineInputBorder(),isDense:true)));
 int parse(String s)=>int.tryParse(s.replaceAll(',','').replaceAll('٬','').trim())??0;
 Future<void> unitDialog(int i) async {
  final u=units[i];final owner=fieldController(u['owner']??'');final resident=fieldController(u['resident']??'');final phone=fieldController(u['phone']??'');final charge=fieldController(u['charge'].toString());final paidC=fieldController(u['paid'].toString());
  await showDialog(context:context,builder:(c)=>Directionality(textDirection:TextDirection.rtl,child:AlertDialog(title:Text('ویرایش واحد '+u['number'].toString()),content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[field(owner,'نام مالک'),field(resident,'نام ساکن / مستأجر'),field(phone,'شماره موبایل',type:TextInputType.phone),field(charge,'شارژ ماهانه (تومان)',type:TextInputType.number),field(paidC,'مبلغ پرداخت‌شده (تومان)',type:TextInputType.number)])),actions:[TextButton(onPressed:()=>Navigator.pop(c),child:const Text('انصراف')),FilledButton(onPressed:()async{units[i]={'number':u['number'],'owner':owner.text.trim(),'resident':resident.text.trim(),'phone':phone.text.trim(),'charge':parse(charge.text),'paid':parse(paidC.text)};await save();if(mounted)setState((){});if(c.mounted)Navigator.pop(c);},child:const Text('ذخیره'))])));
  owner.dispose();resident.dispose();phone.dispose();charge.dispose();paidC.dispose();
 }
 Future<void> addUnit()async{units.add({'number':units.length+1,'owner':'','resident':'','phone':'','charge':0,'paid':0});await save();if(mounted)setState((){});}
 Future<void> bulkDialog()async{
  final c=fieldController(units.isEmpty?'0':units.first['charge'].toString());
  await showDialog(context:context,builder:(ctx)=>Directionality(textDirection:TextDirection.rtl,child:AlertDialog(title:const Text('شارژ همه واحدها'),content:field(c,'مبلغ شارژ (تومان)',type:TextInputType.number),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('انصراف')),FilledButton(onPressed:()async{for(final u in units){u['charge']=parse(c.text);}await save();if(mounted)setState((){});if(ctx.mounted)Navigator.pop(ctx);},child:const Text('ثبت'))])));
  c.dispose();
 }
 Widget financePage()=>ListView(padding:const EdgeInsets.all(16),children:[
  const Text('دفتر مالی',style:TextStyle(fontSize:20,fontWeight:FontWeight.bold,color:ink)),Row(children:[stat('درآمد',incomes,green),stat('هزینه',costs,Colors.deepOrange)]),tile('ثبت درآمد یا هزینه','افزودن تراکنش',Icons.add,entryDialog),
  if(entries.isEmpty)const Padding(padding:EdgeInsets.all(20),child:Text('تراکنشی ثبت نشده است.')),
  ...entries.asMap().entries.toList().reversed.map((x){final e=x.value;final inc=e['kind']=='income';return Card(color:Colors.white,elevation:0,child:ListTile(leading:Icon(inc?Icons.south:Icons.north,color:inc?green:Colors.deepOrange),title:Text(e['title']),subtitle:Text(inc?'درآمد':'هزینه'),trailing:Row(mainAxisSize:MainAxisSize.min,children:[Text(money(numOf(e['amount']))+' تومان'),IconButton(onPressed:()async{entries.removeAt(x.key);await save();if(mounted)setState((){});},icon:const Icon(Icons.delete_outline,color:Colors.red))])));})
 ]);
 Future<void> entryDialog()async{
  final title=TextEditingController(),amount=TextEditingController();String kind='expense';
  await showDialog(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,refresh)=>Directionality(textDirection:TextDirection.rtl,child:AlertDialog(title:const Text('ثبت درآمد / هزینه'),content:Column(mainAxisSize:MainAxisSize.min,children:[field(title,'شرح'),field(amount,'مبلغ (تومان)',type:TextInputType.number),DropdownButtonFormField<String>(value:kind,items:const[DropdownMenuItem(value:'income',child:Text('درآمد')),DropdownMenuItem(value:'expense',child:Text('هزینه'))],onChanged:(v)=>refresh(()=>kind=v??'expense'))]),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('انصراف')),FilledButton(onPressed:()async{if(title.text.trim().isEmpty||parse(amount.text)<=0)return;entries.add({'title':title.text.trim(),'amount':parse(amount.text),'kind':kind});await save();if(mounted)setState((){});if(ctx.mounted)Navigator.pop(ctx);},child:const Text('ذخیره'))]))));
  title.dispose();amount.dispose();
 }
 Widget morePage()=>ListView(padding:const EdgeInsets.all(16),children:[const Text('امکانات',style:TextStyle(fontSize:20,fontWeight:FontWeight.bold)),tile('تعیین شارژ همه واحدها','ویرایش گروهی',Icons.price_change,bulkDialog),tile('ثبت درآمد یا هزینه','دفتر مالی',Icons.post_add,entryDialog),tile('مشاهده واحدها','ویرایش اطلاعات',Icons.apartment,()=>setState(()=>tab=1)),const Card(color:Colors.white,child:Padding(padding:EdgeInsets.all(16),child:Text('این نسخه برای مدیر ساختمان است. اطلاعات روی همین گوشی ذخیره می‌شود. ورود ساکنان از گوشی دیگر، همگام‌سازی، پیامک و پرداخت اینترنتی نیازمند سرور و اتصال سرویس‌های مربوط است.')))]);
}
