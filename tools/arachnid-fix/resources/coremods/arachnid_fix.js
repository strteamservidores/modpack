// Original runtime patches. Pinned to ARACHNID 2.5.1; do not apply to other versions.
var O=Java.type('org.objectweb.asm.Opcodes');
var InsnList=Java.type('org.objectweb.asm.tree.InsnList');
var Insn=Java.type('org.objectweb.asm.tree.InsnNode');
var Var=Java.type('org.objectweb.asm.tree.VarInsnNode');
var Call=Java.type('org.objectweb.asm.tree.MethodInsnNode');
var TypeInsn=Java.type('org.objectweb.asm.tree.TypeInsnNode');
var API=Java.type('net.minecraftforge.coremod.api.ASMAPI');
var H='adventureplus/arachnidfix/Hooks';
var E='com/thesmiley7/arachnid/events/SpiderEvents';
var P='com/thesmiley7/arachnid/entity/SpiderEntity';
var S='com/thesmiley7/arachnid/entity/SnakeEntity';
var B='com/thesmiley7/arachnid/brain/SpiderBrain';
var PT=P+'$LivingTarget';
var BLOCK='net/minecraft/core/BlockPos';
function list(){return new InsnList();}
function hook(name,desc){return new Call(O.INVOKESTATIC,H,name,desc,false);}
function method(c,name,desc){for(var i=0;i<c.methods.size();i++){var m=c.methods.get(i);if(String(m.name)===name&&String(m.desc)===desc)return m;}throw Error('Missing '+name+desc);}
function calls(m,owner,name){var a=m.instructions.toArray(),r=[];for(var i=0;i<a.length;i++)if(a[i] instanceof Call&&String(a[i].owner)===owner&&String(a[i].name)===name)r.push(a[i]);return r;}
function exactly(a,n,what){if(a.length!==n)throw Error(what+': expected '+n+' found '+a.length);}
function log(s){API.log('INFO','[Adventure+ Arachnid Fix] '+s);}
function wrapDouble(m,names,hookName,withThis){
 var a=m.instructions.toArray(),found=0;
 for(var i=0;i<a.length;i++){var n=a[i];if(n.getOpcode()!==O.LDC)continue;
  if(names.indexOf(Number(n.cst))<0)continue;
  var l=list();if(withThis)l.add(new Var(O.ALOAD,0));
  l.add(hook(hookName,withThis?'(DLjava/lang/Object;)D':'(D)D'));m.instructions.insert(n,l);found++;}
 exactly({length:found},names.length,hookName);m.maxStack+=1;
}
function transformEvents(c){
 var tick=method(c,'tick','(Lnet/minecraftforge/event/TickEvent$ServerTickEvent;)V');
 var run=calls(tick,E,'run');exactly(run,1,'automatic run');
 var f=method(c,'findSpot','(Lnet/minecraft/server/level/ServerLevel;Lnet/minecraft/server/level/ServerPlayer;IDD)Lnet/minecraft/core/BlockPos;');
 var group=method(c,'spawnGroup','(Lnet/minecraft/server/level/ServerLevel;Lnet/minecraft/server/level/ServerPlayer;Lcom/thesmiley7/arachnid/events/SpiderEvents$Group;DZ)Ljava/util/List;');
 var near=calls(group,E,'near');exactly(near,1,'widow near');
 var caps=calls(group,E+'$Group','count');exactly(caps,2,'group count');
 var originalRun=method(c,'run','(Lnet/minecraft/server/MinecraftServer;Ljava/util/Collection;)I');var web=calls(originalRun,E,'placeWebs');exactly(web,1,'event webs');
 tick.instructions.set(run[0],hook('runAutomatic','(Ljava/lang/Object;Ljava/util/Collection;)I'));
 // Replace only the position-search method, not creature construction or event progression.
 f.instructions.clear();f.tryCatchBlocks.clear();if(f.localVariables!==null)f.localVariables.clear();
 f.visibleLocalVariableAnnotations=null;f.invisibleLocalVariableAnnotations=null;
 var x=f.instructions;x.add(new Var(O.ALOAD,0));x.add(new Var(O.ALOAD,1));x.add(new Var(O.ILOAD,2));x.add(new Var(O.DLOAD,3));x.add(new Var(O.DLOAD,5));x.add(hook('spawnSpot','(Ljava/lang/Object;Ljava/lang/Object;IDD)Ljava/lang/Object;'));x.add(new TypeInsn(O.CHECKCAST,BLOCK));x.add(new Insn(O.ARETURN));f.maxStack=7;f.maxLocals=7;
 // Extra group members must obey the same safety rules.
 var l=list();l.add(new Var(O.ALOAD,0));l.add(new Var(O.ALOAD,1));l.add(new Var(O.ALOAD,7));l.add(new Call(O.INVOKESTATIC,E,'need','(Lcom/thesmiley7/arachnid/common/Species;)I',false));l.add(hook('validateNear','(Ljava/lang/Object;Ljava/lang/Object;Ljava/lang/Object;I)Ljava/lang/Object;'));l.add(new TypeInsn(O.CHECKCAST,BLOCK));group.instructions.insert(near[0],l);
 for(var i=0;i<caps.length;i++)group.instructions.insert(caps[i],hook('capGroup','(I)I'));
 originalRun.instructions.set(web[0],hook('eventWebs','(Ljava/lang/Object;Ljava/lang/Object;III)I'));group.maxStack+=4;
 log('Automatic target, spawn search, group cap and event webs applied.');return c;
}
function transformSpider(c){
 var f=method(c,'findTarget','()Lnet/minecraft/world/entity/player/Player;');
 var a=calls(f,P,'m_21133_');exactly(a,1,'spider target range');
 var l=list();l.add(new Var(O.ALOAD,0));l.add(hook('spiderRange','(DLjava/lang/Object;)D'));f.instructions.insert(a[0],l);
 wrapDouble(method(c,'m_6785_','(D)Z'),[9216],'despawnSquared',false);
 var tick=method(c,'serverTick','()V');var bt=calls(tick,B,'tick');exactly(bt,1,'brain tick');var q=list();q.add(new Var(O.ALOAD,0));q.add(hook('updateBrainRange','(Ljava/lang/Object;)V'));tick.instructions.insertBefore(bt[0],q);
 f.maxStack+=1;tick.maxStack+=1;log('Spider event range and despawn applied.');return c;
}
function transformSnake(c){
 wrapDouble(method(c,'findTarget','()Lnet/minecraft/world/entity/player/Player;'),[4096,2304],'snakeRangeSquared',true);
 wrapDouble(method(c,'m_6785_','(D)Z'),[16384],'despawnSquared',false);
 log('Snake event range and despawn applied.');return c;
}
function transformBrain(c){
 var m=method(c,'doJump','(DLcom/thesmiley7/arachnid/brain/SpiderBrain$Target;Lorg/joml/Vector3d;)V');
 var first=list();first.add(new Var(O.ALOAD,0));first.add(hook('beginJump','(Ljava/lang/Object;)V'));m.instructions.insert(first);
 var a=m.instructions.toArray(),r=0;for(var i=0;i<a.length;i++)if(a[i].getOpcode()===O.RETURN){var l=list();l.add(new Var(O.ALOAD,0));l.add(hook('finishJump','(Ljava/lang/Object;)V'));m.instructions.insertBefore(a[i],l);r++;}
 exactly({length:r},1,'jump return');m.maxStack+=1;log('Jump collision sweep applied.');return c;
}
function transformPlayerTarget(c){
 var names=['hurt','bite'];for(var i=0;i<names.length;i++){
  var m=method(c,names[i],'(FLorg/joml/Vector3d;)V');var a=calls(m,PT,'strike');exactly(a,1,names[i]+' strike');
  m.instructions.set(a[0],hook('guardedStrike','(Ljava/lang/Object;FLjava/lang/Object;Z)Z'));
 }log('Spider attack line-of-sight applied.');return c;
}
function target(name,fn){return {target:{type:'CLASS',name:name.replace(/\//g,'.')},transformer:fn};}
function initializeCoreMod(){return {
 'adventureplus_events':target(E,transformEvents),
 'adventureplus_spider':target(P,transformSpider),
 'adventureplus_snake':target(S,transformSnake),
 'adventureplus_jump':target(B,transformBrain),
 'adventureplus_strike':target(PT,transformPlayerTarget)
};}
