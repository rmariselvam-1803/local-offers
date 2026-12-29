import 'package:flutter/material.dart';
import 'push_transport.dart';
class PushControls extends StatefulWidget {
  const PushControls({super.key});
  @override
  State<PushControls> createState() => _PushControlsState();
}
class _PushControlsState extends State<PushControls> {
  bool busy=false;
  String message='Enable notifications on this device for new local offers and admin updates.';
  Future<void> update(bool enabled) async {
    setState(()=>busy=true);
    try {final result=await (enabled?enablePush():disablePush());if(mounted)setState(()=>message=result);}
    catch(_){if(mounted)setState(()=>message='Could not update notifications. Check browser permission and Firebase setup, then try again.');}
    finally{if(mounted)setState(()=>busy=false);}
  }
  @override
  Widget build(BuildContext context)=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(message),const SizedBox(height:12),Wrap(spacing:10,runSpacing:8,children:[FilledButton.icon(onPressed:busy?null:()=>update(true),icon:const Icon(Icons.notifications_active_outlined),label:Text(busy?'Please wait…':'Enable on this device')),OutlinedButton(onPressed:busy?null:()=>update(false),child:const Text('Disable on this device'))])]);
}
