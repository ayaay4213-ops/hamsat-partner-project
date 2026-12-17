import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/network/supabase_service.dart';
import '../../../core/theme/hamsat_theme.dart';

class HamsatRoomBackgroundScreen extends StatefulWidget {
  const HamsatRoomBackgroundScreen({super.key,required this.roomId,required this.ownerId});
  final String roomId;
  final String ownerId;
  @override
  State<HamsatRoomBackgroundScreen> createState()=>_HamsatRoomBackgroundScreenState();
}

class _HamsatRoomBackgroundScreenState extends State<HamsatRoomBackgroundScreen>{
  final SupabaseClient _db=HamsatSupabase.client;
  List<Map<String,dynamic>> _items=[];
  Set<String> _owned={};
  String? _selected;
  bool _loading=true;
  final Set<String> _busy={};
  String? _error;
  bool get _isOwner=>_db.auth.currentUser?.id==widget.ownerId;

  @override
  void initState(){super.initState();_load();}

  Future<void> _load() async{
    setState(()=>_loading=true);
    try{
      final results=await Future.wait([
        _db.from('shop_items').select('id,name,item_type,price,rarity,image_url,animation_url,duration_days').eq('active',true).eq('item_type','room_background').order('price'),
        _db.from('user_inventory').select('item_id,expires_at').eq('user_id',_db.auth.currentUser!.id),
        _db.from('rooms').select('background_item_id').eq('id',widget.roomId).maybeSingle(),
      ]);
      final inventory=List<Map<String,dynamic>>.from(results[1] as List);
      final now=DateTime.now().toUtc();
      final owned=<String>{};
      for(final row in inventory){
        final expiry=DateTime.tryParse(row['expires_at']?.toString()??'');
        if(expiry==null||expiry.isAfter(now))owned.add(row['item_id'].toString());
      }
      if(!mounted)return;
      setState((){
        _items=List<Map<String,dynamic>>.from(results[0] as List);
        _owned=owned;
        _selected=(results[2] as Map?)?['background_item_id']?.toString();
      });
    }catch(e){if(mounted)setState(()=>_error=e.toString());}
    if(mounted)setState(()=>_loading=false);
  }

  Future<void> _run(String id,Future<void> Function() action)async{
    if(_busy.contains(id))return;
    setState(()=>_busy.add(id));
    try{await action();}
    catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('تعذر التنفيذ: $e')));}
    finally{if(mounted)setState(()=>_busy.remove(id));}
  }

  Future<void> _buy(Map<String,dynamic> item)=>_run(item['id'].toString(),()async{
    await _db.rpc('purchase_shop_item',params:{'p_item_id':item['id'].toString()});
    await _load();
    if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('تمت إضافة الخلفية إلى مقتنياتك.')));
  });

  Future<void> _apply(String? itemId)=>_run('apply',()async{
    await _db.from('rooms').update({'background_item_id':itemId}).eq('id',widget.roomId).eq('owner_id',widget.ownerId);
    if(!mounted)return;
    Navigator.of(context).pop(true);
  });

  @override
  Widget build(BuildContext context)=>SafeArea(
    child:Column(children:[
      Padding(padding:const EdgeInsets.fromLTRB(16,14,16,8),child:Row(children:[
        const Expanded(child:Text('خلفيات الغرفة',style:TextStyle(color:Color(0xFFF4E7CC),fontSize:18,fontWeight:FontWeight.w800))),
        IconButton(onPressed:()=>Navigator.pop(context),icon:const Icon(Icons.close,color:HamsatColors.gold)),
      ])),
      if(!_isOwner)const Padding(padding:EdgeInsets.all(16),child:Text('تغيير الخلفية متاح لمضيف الغرفة فقط.',style:TextStyle(color:Colors.white70))),
      if(_loading)const Expanded(child:Center(child:CircularProgressIndicator(color:HamsatColors.gold)))
      else Expanded(child:RefreshIndicator(color:HamsatColors.gold,onRefresh:_load,child:ListView(
        padding:const EdgeInsets.all(14),
        children:[
          if(_error!=null)Text(_error!,style:const TextStyle(color:Colors.orangeAccent)),
          if(_isOwner)Card(color:const Color(0xFF211A12),child:ListTile(
            leading:const Icon(Icons.wallpaper,color:HamsatColors.gold),
            title:const Text('الخلفية الافتراضية',style:TextStyle(color:Color(0xFFF4E7CC))),
            subtitle:const Text('استخدام خلفية الغرفة الأساسية',style:TextStyle(color:Colors.white54,fontSize:11)),
            trailing:_selected==null?const Icon(Icons.check_circle,color:HamsatColors.gold):null,
            onTap:_busy.contains('apply')?null:()=>_apply(null),
          )),
          ..._items.map((item){
            final id=item['id'].toString();
            final owned=_owned.contains(id);
            final selected=_selected==id;
            final image=item['image_url']?.toString();
            final busy=_busy.contains(id)||_busy.contains('apply');
            return Card(color:const Color(0xFF211A12),clipBehavior:Clip.antiAlias,child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
              SizedBox(height:132,child:image!=null&&image.isNotEmpty?Image.network(image,fit:BoxFit.cover,errorBuilder:(_,__,___)=>_imagePlaceholder()):_imagePlaceholder()),
              Padding(padding:const EdgeInsets.fromLTRB(12,9,12,10),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
                Row(children:[
                  Expanded(child:Text(item['name'].toString(),textDirection:TextDirection.rtl,style:const TextStyle(color:Color(0xFFF4E7CC),fontWeight:FontWeight.w700))),
                  Text((item['price'] as num? ?? 0)==0?'مجانية':'${item['price']} عملة',style:const TextStyle(color:HamsatColors.gold,fontSize:12)),
                ]),
                const SizedBox(height:7),
                if(selected)const Text('مطبّقة حالياً',style:TextStyle(color:HamsatColors.gold,fontSize:12))
                else if(owned)
                  OutlinedButton(onPressed:busy||!_isOwner?null:()=>_apply(id),child:const Text('تطبيق في الغرفة'))
                else
                  FilledButton(onPressed:busy||!_isOwner?null:()=>_buy(item),child:Text(busy?'جارٍ التنفيذ...':'امتلاك الخلفية')),
              ])),
            ]));
          }),
        ],
      ))),
    ]),
  );

  Widget _imagePlaceholder()=>Container(color:const Color(0xFF17120D),child:const Center(child:Icon(Icons.image_outlined,color:HamsatColors.gold,size:38)));
}
