import 'package:flutter/material.dart';
import '../../../core/widgets/hamsat_svg_icon.dart';
import '../../../core/network/supabase_service.dart';
import '../../../core/theme/hamsat_theme.dart';

class HamsatAgencyScreen extends StatefulWidget {
  const HamsatAgencyScreen({super.key});
  @override
  State<HamsatAgencyScreen> createState() => _HamsatAgencyScreenState();
}

class _HamsatAgencyScreenState extends State<HamsatAgencyScreen> {
  late Future<_AgencyData> _data;
  final Set<String> _busy = {};

  @override
  void initState() { super.initState(); _data = _load(); }

  Future<_AgencyData> _load() async {
    final client = HamsatSupabase.client;
    final user = client.auth.currentUser;
    if (user == null) throw Exception('يرجى تسجيل الدخول أولاً.');
    final packages = List<Map<String,dynamic>>.from(await client
      .from('topup_packages')
      .select('id,name,coins,price_dzd')
      .eq('active',true)
      .order('sort_order'));
    final memberships = List<Map<String,dynamic>>.from(await client
      .from('agency_members').select('agency_id,member_role,status,joined_at')
      .eq('user_id',user.id).eq('status','active'));
    if (memberships.isEmpty) return _AgencyData(agencies:[],recharges:[],packages:packages);
    final ids = memberships.map((m)=>m['agency_id'].toString()).toList();
    final agencies = List<Map<String,dynamic>>.from(await client.from('agencies')
      .select('id,name,agency_type,status,commission_percent,agent_commission_percent')
      .inFilter('id',ids));
    final recharges = List<Map<String,dynamic>>.from(await client.from('agency_recharges')
      .select('id,agency_id,package_id,coins,price_dzd,total_commission_dzd,agent_commission_dzd,agency_commission_dzd,payment_method,created_at')
      .inFilter('agency_id',ids).order('created_at',ascending:false).limit(100));
    final byId={for(final a in agencies)a['id'].toString():a};
    final joined=<Map<String,dynamic>>[];
    for(final membership in memberships){
      final agency=byId[membership['agency_id'].toString()];
      if(agency==null)continue;
      final memberRows=List<Map<String,dynamic>>.from(await client.from('agency_members')
        .select('user_id,member_role,status,joined_at').eq('agency_id',membership['agency_id']).eq('status','active'));
      final userIds=memberRows.map((m)=>m['user_id'].toString()).toList();
      final profiles=userIds.isEmpty?<Map<String,dynamic>>[]:List<Map<String,dynamic>>.from(await client.from('profiles')
        .select('id,public_id,display_name,avatar_url').inFilter('id',userIds));
      final profileById={for(final p in profiles)p['id'].toString():p};
      final role=membership['member_role'].toString();
      final canManage=role=='owner'||role=='manager';
      final canViewHostStats=canManage||role=='host';
      final stats=canViewHostStats
        ? List<Map<String,dynamic>>.from(await client.from('agency_host_daily_stats')
            .select('host_id,stat_date,live_seconds,gift_coins,session_count')
            .eq('agency_id',membership['agency_id'])
            .order('stat_date',ascending:false).limit(60))
        : <Map<String,dynamic>>[];
      final agentWallet=await client.from('agent_commission_wallets')
        .select('balance_dzd').eq('user_id',user.id).maybeSingle();
      final agencyWallet=canManage
        ? await client.from('agency_wallets').select('balance_dzd')
            .eq('agency_id',membership['agency_id']).maybeSingle()
        : null;
      joined.add({
        ...membership,
        'agency':agency,
        'packages':packages,
        'members':memberRows.map((m)=>({...m,'profile':profileById[m['user_id'].toString()]})).toList(),
        'hostStats':stats.map((row)=>({...row,'profile':profileById[row['host_id'].toString()]})).toList(),
        'agentCommissionBalance':agentWallet?['balance_dzd']??0,
        'agencyBalance':agencyWallet?['balance_dzd']??0,
      });
    }
    return _AgencyData(agencies:joined,recharges:recharges,packages:packages);
  }

  Future<void> _refresh() async { final next=_load();setState(()=>_data=next);await next; }

  Future<void> _addMember(Map<String,dynamic> membership) async {
    final agency=Map<String,dynamic>.from(membership['agency'] as Map);
    final publicIdController=TextEditingController();
    String role='agent';
    final type=agency['agency_type'].toString();
    final choices=<String>['support'];
    if(type=='recharge'||type=='both')choices.add('agent');
    if(type=='hosts'||type=='both')choices.add('host');
    if(membership['member_role']=='owner')choices.insert(0,'manager');
    role=choices.first;
    final confirmed=await showDialog<bool>(context:context,builder:(dialogContext)=>StatefulBuilder(
      builder:(context,setDialogState)=>AlertDialog(
        backgroundColor:HamsatColors.surface,
        title:const Text('إضافة عضو للوكالة',style:TextStyle(color:HamsatColors.gold)),
        content:Column(mainAxisSize:MainAxisSize.min,children:[
          TextField(controller:publicIdController,keyboardType:TextInputType.number,
            decoration:const InputDecoration(labelText:'المعرّف العام للعضو',hintText:'Public ID')),
          const SizedBox(height:12),
          DropdownButtonFormField<String>(value:role,dropdownColor:HamsatColors.surface,
            decoration:const InputDecoration(labelText:'الدور'),
            items:choices.map((v)=>DropdownMenuItem(value:v,child:Text(_role(v)))).toList(),
            onChanged:(v){if(v!=null)setDialogState(()=>role=v);}),
        ]),
        actions:[
          TextButton(onPressed:()=>Navigator.pop(dialogContext,false),child:const Text('إلغاء')),
          FilledButton(onPressed:()=>Navigator.pop(dialogContext,true),child:const Text('إضافة')),
        ],
      ),
    ));
    if(confirmed!=true)return;
    final publicId=int.tryParse(publicIdController.text.trim());
    publicIdController.dispose();
    if(publicId==null||publicId<=0){
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('أدخلي المعرّف العام بشكل صحيح.')));
      return;
    }
    final id=agency['id'].toString();
    await _perform('add-$id',()async{
      await HamsatSupabase.client.rpc('agency_add_member',params:{
        'p_agency_id':id,'p_member_public_id':publicId,'p_role':role,
      });
      await _refresh();
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('تمت إضافة العضو للوكالة.')));
    });
  }

  Future<void> _removeMember(Map<String,dynamic> membership,Map<String,dynamic> member) async {
    final agency=Map<String,dynamic>.from(membership['agency'] as Map);
    final profile=member['profile'] as Map<String,dynamic>?;
    final publicId=profile?['public_id'];
    if(publicId==null)return;
    final name=(profile?['display_name']??'هذا العضو').toString();
    final confirm=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
      backgroundColor:HamsatColors.surface,
      title:const Text('إزالة عضو',style:TextStyle(color:HamsatColors.gold)),
      content:Text('هل تريدين إزالة $name من الوكالة؟',style:const TextStyle(color:Color(0xFFF4E7CC))),
      actions:[
        TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('إلغاء')),
        FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('إزالة')),
      ],
    ));
    if(confirm!=true)return;
    final id=agency['id'].toString();
    await _perform('remove-$publicId',()async{
      await HamsatSupabase.client.rpc('agency_remove_member',params:{
        'p_agency_id':id,'p_member_public_id':publicId,
      });
      await _refresh();
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('تمت إزالة العضو.')));
    });
  }

  Future<void> _recharge(Map<String,dynamic> membership) async {
    final agency=Map<String,dynamic>.from(membership['agency'] as Map);
    final packages=List<Map<String,dynamic>>.from(membership['packages'] as List? ?? const []);
    if(packages.isEmpty){
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content:Text('لا توجد باقات شحن مفعّلة حالياً.')));
      return;
    }
    final targetController=TextEditingController();
    final methodController=TextEditingController(text:'نقداً');
    final referenceController=TextEditingController();
    String packageId=packages.first['id'].toString();
    final confirmed=await showDialog<bool>(context:context,builder:(dialogContext)=>StatefulBuilder(
      builder:(context,setDialogState)=>AlertDialog(
        backgroundColor:HamsatColors.surface,
        title:const Text('شحن رصيد عضو',style:TextStyle(color:HamsatColors.gold)),
        content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
          TextField(controller:targetController,keyboardType:TextInputType.number,
            decoration:const InputDecoration(labelText:'المعرّف العام للمستلم')),
          const SizedBox(height:10),
          DropdownButtonFormField<String>(
            value:packageId,
            dropdownColor:HamsatColors.surface,
            decoration:const InputDecoration(labelText:'باقة الشحن'),
            items:packages.map((p)=>DropdownMenuItem(
              value:p['id'].toString(),
              child:Text('${p['name']} • ${p['coins']} رصيد • ${p['price_dzd']} دج'),
            )).toList(),
            onChanged:(value){if(value!=null)setDialogState(()=>packageId=value);},
          ),
          const SizedBox(height:10),
          TextField(controller:methodController,decoration:const InputDecoration(labelText:'طريقة استلام الدفع')),
          const SizedBox(height:10),
          TextField(controller:referenceController,decoration:const InputDecoration(labelText:'رقم مرجع الدفع')),
        ])),
        actions:[
          TextButton(onPressed:()=>Navigator.pop(dialogContext,false),child:const Text('إلغاء')),
          FilledButton(onPressed:()=>Navigator.pop(dialogContext,true),child:const Text('تأكيد الشحن')),
        ],
      ),
    ));
    final publicId=int.tryParse(targetController.text.trim());
    final paymentMethod=methodController.text.trim();
    final paymentReference=referenceController.text.trim();
    targetController.dispose();
    methodController.dispose();
    referenceController.dispose();
    if(confirmed!=true)return;
    if(publicId==null||publicId<=0||paymentMethod.length<2||paymentReference.length<4){
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content:Text('تحققي من المعرّف وطريقة الدفع ورقم المرجع.')));
      return;
    }
    final id=agency['id'].toString();
    await _perform('recharge-$id',()async{
      final result=await HamsatSupabase.client.rpc('agent_recharge_user',params:{
        'p_agency_id':id,
        'p_target_public_id':publicId,
        'p_package_id':packageId,
        'p_payment_method':paymentMethod,
        'p_payment_reference':paymentReference,
      });
      await _refresh();
      final response=Map<String,dynamic>.from(result as Map);
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content:Text('تم الشحن: ${response['coins']} رصيد. عمولتك: ${response['commission_dzd']} دج.')));
    });
  }

  Future<void> _perform(String key,Future<void> Function() action)async{
    if(_busy.contains(key))return;
    setState(()=>_busy.add(key));
    try{await action();}
    catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('تعذر تنفيذ العملية: $e')));}
    finally{if(mounted)setState(()=>_busy.remove(key));}
  }

  @override
  Widget build(BuildContext context)=>Scaffold(
    backgroundColor:HamsatColors.background,
    appBar:AppBar(backgroundColor:HamsatColors.background,foregroundColor:HamsatColors.gold,title:const Text('الوكالات')),
    body:RefreshIndicator(color:HamsatColors.gold,onRefresh:_refresh,child:FutureBuilder<_AgencyData>(
      future:_data,builder:(context,snapshot){
        if(snapshot.connectionState!=ConnectionState.done)return const Center(child:CircularProgressIndicator(color:HamsatColors.gold));
        if(snapshot.hasError)return ListView(children:[const SizedBox(height:100),Center(child:Text('تعذر تحميل بيانات الوكالة\n${snapshot.error}',textAlign:TextAlign.center,style:const TextStyle(color:Colors.white70)))]);
        final data=snapshot.data!;
        if(data.agencies.isEmpty)return ListView(children:const [SizedBox(height:120),HamsatSvgIcon(name:'agency',size:44),SizedBox(height:14),Center(child:Text('لا يوجد انتساب وكالة نشط لهذا الحساب',style:TextStyle(color:Color(0xFFF4E7CC))))]);
        return ListView(padding:const EdgeInsets.all(16),children:[
          const Text('انتساباتك',textDirection:TextDirection.rtl,style:TextStyle(color:Color(0xFFF4E7CC),fontSize:17,fontWeight:FontWeight.w800)),
          const SizedBox(height:10),
          ...data.agencies.map(_agencyCard),
          const SizedBox(height:12),
          const Text('سجل عمليات الشحن',textDirection:TextDirection.rtl,style:TextStyle(color:Color(0xFFF4E7CC),fontSize:17,fontWeight:FontWeight.w800)),
          const SizedBox(height:8),
          if(data.recharges.isEmpty)const Padding(padding:EdgeInsets.all(20),child:Center(child:Text('لا توجد عمليات شحن مسجلة',style:TextStyle(color:Colors.white54))))
          else ...data.recharges.map((row)=>Container(margin:const EdgeInsets.only(bottom:8),decoration:BoxDecoration(color:HamsatColors.surface,borderRadius:BorderRadius.circular(13),border:Border.all(color:HamsatColors.gold.withValues(alpha:.12))),child:ListTile(
            title:Text('${row['coins']} رصيد',style:const TextStyle(color:Color(0xFFF4E7CC))),
            subtitle:Text('${row['payment_method']} • ${_date(row['created_at']?.toString())}',style:const TextStyle(color:Colors.white54,fontSize:10)),
            trailing:Text('${row['price_dzd']} دج',style:const TextStyle(color:HamsatColors.gold,fontWeight:FontWeight.w800)),
          ))),
        ]);
      },
    )),
  );

  Widget _agencyCard(Map<String,dynamic> membership){
    final agency=Map<String,dynamic>.from(membership['agency'] as Map);
    final members=List<Map<String,dynamic>>.from(membership['members'] as List? ?? const []);
    final hostStats=List<Map<String,dynamic>>.from(membership['hostStats'] as List? ?? const []);
    final packages=List<Map<String,dynamic>>.from(membership['packages'] as List? ?? const []);
    final memberRole=membership['member_role'].toString();
    final canManage=memberRole=='owner'||memberRole=='manager';
    final canRecharge=(agency['agency_type']=='recharge'||agency['agency_type']=='both')
      && ['owner','manager','agent'].contains(memberRole);
    return Container(margin:const EdgeInsets.only(bottom:10),padding:const EdgeInsets.all(15),
      decoration:BoxDecoration(color:HamsatColors.surface,borderRadius:BorderRadius.circular(15),border:Border.all(color:HamsatColors.gold.withValues(alpha:.2))),
      child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        Text(agency['name'].toString(),textDirection:TextDirection.rtl,style:const TextStyle(color:HamsatColors.gold,fontWeight:FontWeight.w800,fontSize:16)),
        const SizedBox(height:6),
        Text('الدور: ${_role(membership['member_role'].toString())}',style:const TextStyle(color:Color(0xFFE9DFC9))),
        Text('النوع: ${agency['agency_type']} • الحالة: ${agency['status']}',style:const TextStyle(color:Colors.white54,fontSize:11)),
        if(canManage)Text('عمولة الوكالة: ${agency['commission_percent']}% • عمولة الوكيل: ${agency['agent_commission_percent']}%',style:const TextStyle(color:Colors.white60,fontSize:11)),
        if(canManage)Text('رصيد الوكالة: ${membership['agencyBalance']} دج',style:const TextStyle(color:HamsatColors.gold,fontSize:12,fontWeight:FontWeight.w700)),
        Text('رصيد عمولتك: ${membership['agentCommissionBalance']} دج',style:const TextStyle(color:Color(0xFFE9DFC9),fontSize:12)),
        if(canRecharge)...[
          const SizedBox(height:10),
          FilledButton.icon(
            onPressed:null,
            icon:const Icon(Icons.lock_outline),
            label:const Text('شحن الوكالة متوقف مؤقتًا للحماية'),
            style:FilledButton.styleFrom(disabledBackgroundColor:Colors.white12,disabledForegroundColor:Colors.white60),
          ),
          const SizedBox(height:6),
          const Text(
            'سنفعّل الشحن بعد ربط تأكيد الدفع الفعلي ومنع إضافة الرصيد أو العمولة قبل التحصيل. لا ترسلي أموالًا اعتمادًا على هذه الشاشة حاليًا.',
            textDirection:TextDirection.rtl,
            style:TextStyle(color:Colors.orangeAccent,fontSize:11,height:1.5),
          ),
        ],
        if(hostStats.isNotEmpty)...[
          const Divider(color:Colors.white12,height:22),
          const Text('إحصائيات المضيفين',style:TextStyle(color:Color(0xFFF4E7CC),fontWeight:FontWeight.w800)),
          ...hostStats.map((row){
            final profile=row['profile'] as Map<String,dynamic>?;
            final minutes=((row['live_seconds'] as num?)?.toInt()??0)~/60;
            return ListTile(
              dense:true,contentPadding:EdgeInsets.zero,
              title:Text(profile?['display_name']?.toString()??'مضيف',style:const TextStyle(color:Color(0xFFE9DFC9),fontSize:12)),
              subtitle:Text('${row['stat_date']} • ${minutes} دقيقة • ${row['session_count']} جلسات',style:const TextStyle(color:Colors.white54,fontSize:10)),
              trailing:Text('${row['gift_coins']} هدايا',style:const TextStyle(color:HamsatColors.gold,fontSize:11)),
            );
          }),
        ],
        if(canManage)...[
          const Divider(color:Colors.white12,height:22),
          Row(children:[
            const Expanded(child:Text('أعضاء الوكالة',style:TextStyle(color:Color(0xFFF4E7CC),fontWeight:FontWeight.w800))),
            IconButton(onPressed:_busy.contains('add-${agency['id']}')?null:()=>_addMember(membership),icon:const Icon(Icons.person_add_alt_1,color:HamsatColors.gold),tooltip:'إضافة عضو'),
          ]),
          ...members.map((member){
            final profile=member['profile'] as Map<String,dynamic>?;
            final memberRole=member['member_role'].toString();
            final isSelf=member['user_id']==HamsatSupabase.client.auth.currentUser?.id;
            final canRemove=!isSelf&&memberRole!='owner'&&(membership['member_role']=='owner'||memberRole!='manager');
            return ListTile(
              dense:true,contentPadding:EdgeInsets.zero,
              leading:CircleAvatar(radius:17,backgroundColor:HamsatColors.scaffoldTop,
                backgroundImage:(profile?['avatar_url']!=null)?NetworkImage(profile!['avatar_url'].toString()):null,
                child:profile?['avatar_url']==null?const Icon(Icons.person,color:HamsatColors.gold,size:17):null),
              title:Text(profile?['display_name']?.toString()??'عضو',style:const TextStyle(color:Color(0xFFE9DFC9))),
              subtitle:Text('#${profile?['public_id']??'—'} • ${_role(memberRole)}',style:const TextStyle(color:Colors.white54,fontSize:10)),
              trailing:canRemove?IconButton(onPressed:_busy.contains('remove-${profile?['public_id']}')?null:()=>_removeMember(membership,member),icon:const Icon(Icons.person_remove_alt_1,color:Colors.orangeAccent,size:19),tooltip:'إزالة العضو'):null,
            );
          }),
        ],
      ]),
    );
  }

  String _role(String value)=>switch(value){
    'owner'=>'مالك','manager'=>'مدير','agent'=>'وكيل','host'=>'مضيف','support'=>'دعم',_=>value,
  };
  String _date(String? value){
    final date=DateTime.tryParse(value??'')?.toLocal();if(date==null)return '';
    return '${date.year}-${date.month.toString().padLeft(2,'0')}-${date.day.toString().padLeft(2,'0')}';
  }
}

class _AgencyData{
  const _AgencyData({required this.agencies,required this.recharges,required this.packages});
  final List<Map<String,dynamic>> agencies;
  final List<Map<String,dynamic>> recharges;
  final List<Map<String,dynamic>> packages;
}
