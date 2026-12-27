package adventureplus.arachnidfix;

import java.lang.reflect.*;
import java.nio.file.*;
import java.util.*;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.ThreadLocalRandom;

/** Independent runtime hooks for the exact ARACHNID 2.5.1 production ABI. */
public final class Hooks {
 private static final String EVENTS="com.thesmiley7.arachnid.events.SpiderEvents";
 private static final String DATA="com.thesmiley7.arachnid.events.EventData";
 private static final String SPIDER="com.thesmiley7.arachnid.entity.SpiderEntity";
 private static final String SNAKE="com.thesmiley7.arachnid.entity.SnakeEntity";
 private static final Map<String,AccessibleObject> CACHE=new ConcurrentHashMap<>();
 private static final Set<String> WARNED=ConcurrentHashMap.newKeySet();
 private static final Properties P=new Properties();
 static { try {
  Path path=Paths.get("config/adventureplus-arachnid-fix.properties");
  Files.createDirectories(path.getParent());
  if(Files.exists(path)) try(var in=Files.newInputStream(path)){P.load(in);}
  else try(var out=Files.newOutputStream(path)){Properties d=new Properties();
   d.setProperty("minSpawnDistance","80");d.setProperty("maxSpawnDistance","120");
   d.setProperty("singleTarget","true");d.setProperty("skipWhenNearbyEventMob","true");
   d.setProperty("outdoorOnly","true");d.setProperty("naturalFloorOnly","true");
   d.setProperty("maxCreaturesPerGroup","3");d.setProperty("eventWebs","false");d.setProperty("maxVerticalDifference","24");
   d.setProperty("jumpCollision","true");d.setProperty("blockSpiderAttacksThroughWalls","true");
   d.store(out,"Adventure+ Arachnid Fix experimental; restart after edits. Interval stays in ARACHNID config.");}
 }catch(Exception e){warn("config",e);} }
 public static void init(){System.out.println("[Adventure+ Arachnid Fix] Experimental hooks loaded; check transformer logs.");}
 private static void warn(String k,Throwable e){if(WARNED.add(k))System.err.println("[Adventure+ Arachnid Fix] "+k+": "+e);}
 private static boolean opt(String k,boolean def){return Boolean.parseBoolean(P.getProperty(k,Boolean.toString(def)));}
 private static int num(String k,int def,int low,int high){try{return Math.max(low,Math.min(high,Integer.parseInt(P.getProperty(k,""+def))));}catch(Exception e){return def;}}
 private static int min(){return num("minSpawnDistance",80,24,112);}
 private static int max(){return Math.max(min()+1,num("maxSpawnDistance",120,32,128));}
 private static Class<?> cls(String name,Object anchor)throws ClassNotFoundException{return Class.forName(name,false,anchor.getClass().getClassLoader());}
 private static Class<?> wrap(Class<?> p){if(p==int.class)return Integer.class;if(p==long.class)return Long.class;if(p==double.class)return Double.class;if(p==float.class)return Float.class;if(p==boolean.class)return Boolean.class;return p;}
 private static boolean compatible(Class<?>[] ps,Object[] as){if(ps.length!=as.length)return false;for(int i=0;i<ps.length;i++)if(as[i]!=null&&!wrap(ps[i]).isInstance(as[i]))return false;return true;}
 private static Object invoke(Object target,String name,Object... a)throws ReflectiveOperationException{
  Class<?> owner=target instanceof Class<?> c?c:target.getClass();Object receiver=target instanceof Class<?>?null:target;
  String key=owner.getName()+"/"+name+"/"+Arrays.toString(Arrays.stream(a).map(x->x==null?Void.class:x.getClass()).toArray());
  Method m=(Method)CACHE.get(key);
  if(m==null){for(Class<?> c=owner;c!=null&&m==null;c=c.getSuperclass())for(Method x:c.getDeclaredMethods())if(x.getName().equals(name)&&compatible(x.getParameterTypes(),a)){m=x;break;}
   if(m==null)for(Method x:owner.getMethods())if(x.getName().equals(name)&&compatible(x.getParameterTypes(),a)){m=x;break;}
   if(m==null)throw new NoSuchMethodException(key);m.setAccessible(true);CACHE.put(key,m);}
  return m.invoke(receiver,a);
 }
 private static Field field(Object o,String name)throws ReflectiveOperationException{
  String key=o.getClass().getName()+"#"+name;Field f=(Field)CACHE.get(key);if(f!=null)return f;
  for(Class<?> c=o.getClass();c!=null;c=c.getSuperclass())try{f=c.getDeclaredField(name);f.setAccessible(true);CACHE.put(key,f);return f;}catch(NoSuchFieldException ignored){}
  throw new NoSuchFieldException(key);
 }
 private static Object get(Object o,String n)throws ReflectiveOperationException{return field(o,n).get(o);}
 private static double d(Object o,String n)throws ReflectiveOperationException{return ((Number)get(o,n)).doubleValue();}
 private static boolean b(Object o,String n)throws ReflectiveOperationException{return (Boolean)get(o,n);}
 private static void set(Object o,String n,Object v)throws ReflectiveOperationException{field(o,n).set(o,v);}
 private static double callD(Object o,String n)throws ReflectiveOperationException{return ((Number)invoke(o,n)).doubleValue();}
 private static boolean callB(Object o,String n,Object...a)throws ReflectiveOperationException{return (Boolean)invoke(o,n,a);}
 private static Object block(Object level,int x,int y,int z)throws ReflectiveOperationException{return cls("net.minecraft.core.BlockPos",level).getConstructor(int.class,int.class,int.class).newInstance(x,y,z);}
 private static double horizontal(double x,double z,Object player)throws ReflectiveOperationException{return Math.hypot(x-callD(player,"m_20185_"),z-callD(player,"m_20189_"));}
 static <T> List<T> select(Collection<T> players,boolean one){List<T> l=new ArrayList<>(players);if(one&&l.size()>1)return List.of(l.get(ThreadLocalRandom.current().nextInt(l.size())));return l;}
 public static int runAutomatic(Object server,Collection<?> players){
  try {
   Class<?> events=cls(EVENTS,server);
   if(opt("skipWhenNearbyEventMob",true)&&nearbyEvent(players)){
    Object level=invoke(server,"m_129783_");Object data=invoke(cls(DATA,server),"get",level);
    invoke(events,"schedule",data,((Number)invoke(level,"m_46467_")).longValue(),get(level,"f_46441_"));
    System.out.println("[Adventure+ Arachnid Fix] Event deferred: previous event creature nearby.");return 0;
   }
   List<?> selected=select(players,opt("singleTarget",true));
   System.out.println("[Adventure+ Arachnid Fix] Automatic event: "+selected.size()+" of "+players.size()+" players.");
   return ((Number)invoke(events,"run",server,selected)).intValue();
  }catch(Exception e){warn("automatic event (blocked)",e);
   try{Object level=invoke(server,"m_129783_"),data=invoke(cls(DATA,server),"get",level);set(data,"next",((Number)invoke(level,"m_46467_")).longValue()+1200L);invoke(data,"m_77762_");}catch(Exception ex){warn("cannot defer failed event",ex);}
   return 0;}
 }
 private static boolean nearbyEvent(Collection<?> players)throws ReflectiveOperationException{
  for(Object p:players){Object level=invoke(p,"m_284548_");
   double x=callD(p,"m_20185_"),y=callD(p,"m_20186_"),z=callD(p,"m_20189_");
   var bb=cls("net.minecraft.world.phys.AABB",level).getConstructor(double.class,double.class,double.class,double.class,double.class,double.class).newInstance(x-160,y-160,z-160,x+160,y+160,z+160);
   for(String n:List.of(SPIDER,SNAKE))for(Object e:(List<?>)invoke(level,"m_45976_",cls(n,level),bb))if(callB(e,"m_6084_")&&b(e,n.equals(SPIDER)?"eventSpider":"eventSnake"))return true;
  }return false;
 }
 private static boolean naturalFloor(Object level,Object pos)throws ReflectiveOperationException{
  if(!opt("naturalFloorOnly",true))return true;
  String s=String.valueOf(invoke(level,"m_8055_",invoke(pos,"m_7495_")));
  for(String id:List.of("grass_block","dirt","coarse_dirt","podzol","rooted_dirt","mycelium","stone","deepslate","sand","red_sand","gravel","snow_block","mud","clay","terracotta","netherrack","soul_sand","soul_soil","basalt","blackstone","end_stone","moss_block","calcite","tuff","dripstone_block","granite","diorite","andesite"))
   if(s.contains("minecraft:"+id+"}"))return true;
  return false;
 }
 private static boolean safe(Object level,Object target,Object pos,int clearance)throws ReflectiveOperationException{
  double x=callD(pos,"m_123341_")+.5,z=callD(pos,"m_123343_")+.5;
  if(horizontal(x,z,target)>max()||horizontal(x,z,target)<min())return false;
  for(Object p:(List<?>)invoke(level,"m_6907_"))if(horizontal(x,z,p)<min())return false;
  if(!callB(level,"m_46805_",pos))return false;
  if(opt("outdoorOnly",true)&&!callB(level,"m_45527_",pos))return false;
  if(!naturalFloor(level,pos))return false;
  if(!callB(cls(EVENTS,level),"standable",level,pos,clearance))return false;
  return true;
 }
 public static Object spawnSpot(Object level,Object target,int clearance,double ignoredMin,double ignoredMax){
  try{
   ThreadLocalRandom rnd=ThreadLocalRandom.current();
   double tx=callD(target,"m_20185_"),tz=callD(target,"m_20189_");int ty=(int)callD(target,"m_146904_");
   Class<?> hm=cls("net.minecraft.world.level.levelgen.Heightmap$Types",level);
   Object ht=hm.getField("MOTION_BLOCKING_NO_LEAVES").get(null);
   for(int i=0;i<64;i++){
    double a=rnd.nextDouble(2*Math.PI),r=rnd.nextDouble(min()+1,max()+0.001);
    int x=(int)Math.floor(tx+Math.cos(a)*r),z=(int)Math.floor(tz+Math.sin(a)*r);
    if(!callB(level,"m_46805_",block(level,x,ty,z)))continue;
    int y=((Number)invoke(level,"m_6924_",ht,x,z)).intValue();
    if(Math.abs(y-ty)>num("maxVerticalDifference",24,8,128)&&opt("outdoorOnly",true))continue;
    Object pos=block(level,x,y,z);
    if(safe(level,target,pos,clearance))return pos;
    if(!opt("outdoorOnly",true))for(int dy=0;dy<=8;dy++)for(int sign:new int[]{-1,1}){
     pos=block(level,x,ty+dy*sign,z);if(safe(level,target,pos,clearance))return pos;
    }
   }
  }catch(Exception e){warn("spawn position (blocked)",e);}
  return null;
 }
 public static Object validateNear(Object pos,Object level,Object player,int clearance){
  try{return pos!=null&&safe(level,player,pos,clearance)?pos:null;}catch(Exception e){warn("group spawn (blocked)",e);return null;}
 }
 public static int capGroup(int original){return Math.min(original,num("maxCreaturesPerGroup",3,1,32));}
 public static int eventWebs(Object level,Object player,int count,int min,int max){
  if(!opt("eventWebs",false))return 0;
  try{return ((Number)invoke(cls(EVENTS,level),"placeWebs",level,player,count,min,max)).intValue();}catch(Exception e){warn("event webs",e);return 0;}
 }
 public static double spiderRange(double original,Object spider){try{return b(spider,"eventSpider")?Math.max(original,max()+24):original;}catch(Exception e){warn("spider range",e);return original;}}
 public static double snakeRangeSquared(double original,Object snake){try{double r=max()+24;return b(snake,"eventSnake")?Math.max(original,r*r):original;}catch(Exception e){warn("snake range",e);return original;}}
 public static double despawnSquared(double original){double r=max()+48;return Math.max(original,r*r);}
 public static void updateBrainRange(Object spider){try{if(b(spider,"eventSpider")){Object brain=get(spider,"brain");if(brain!=null)set(brain,"lurkRange",Math.max(d(brain,"lurkRange"),max()+24.0));}}catch(Exception e){warn("brain range",e);}}
 private static final ThreadLocal<double[]> JUMP_START=new ThreadLocal<>();
 public static void beginJump(Object brain){JUMP_START.set(captureJump(brain));}
 public static void finishJump(Object brain){double[] p=JUMP_START.get();JUMP_START.remove();guardJump(brain,p);}
 public static double[] captureJump(Object brain){
  try{if(!opt("jumpCollision",true)||!b(get(brain,"species"),"jumper"))return null;Object p=get(brain,"pos");return new double[]{d(p,"x"),d(p,"y"),d(p,"z")};}catch(Exception e){warn("jump capture",e);return null;}
 }
 static boolean overlap(double ax,double ay,double az,double bx,double by,double bz,double cx,double cy,double cz,double dx,double dy,double dz){return ax<dx&&bx>cx&&ay<dy&&by>cy&&az<dz&&bz>cz;}
 private static boolean collides(Object w,double x,double y,double z,double r,double h)throws ReflectiveOperationException{
  for(int bx=(int)Math.floor(x-r);bx<=Math.floor(x+r);bx++)for(int bz=(int)Math.floor(z-r);bz<=Math.floor(z+r);bz++)for(int by=(int)Math.floor(y-h);by<=Math.floor(y+h);by++)
   for(Object a:(List<?>)invoke(w,"boxes",bx,by,bz))
    if(overlap(x-r,y-h,z-r,x+r,y+h,z+r,d(a,"f_82288_"),d(a,"f_82289_"),d(a,"f_82290_"),d(a,"f_82291_"),d(a,"f_82292_"),d(a,"f_82293_")))return true;
  return false;
 }
 public static void guardJump(Object brain,double[] prev){
  if(prev==null)return;
  try{
   Object p=get(brain,"pos"),w=get(brain,"w");double x=d(p,"x"),y=d(p,"y"),z=d(p,"z");
   double dx=x-prev[0],dy=y-prev[1],dz=z-prev[2],len=Math.sqrt(dx*dx+dy*dy+dz*dz);
   if(len<1e-6)return;
   double stand=d(brain,"hStand"),r=Math.max(.10,Math.min(.75,stand*.42)),h=Math.max(.08,Math.min(.60,stand*.30));
   int steps=Math.min(128,(int)Math.ceil(len/.12));double last=0;
   for(int i=1;i<=steps;i++){double t=(double)i/steps;
    if(collides(w,prev[0]+t*dx,prev[1]+t*dy,prev[2]+t*dz,r,h)){
     invoke(p,"set",prev[0]+last*dx,prev[1]+last*dy,prev[2]+last*dz);
     invoke(get(brain,"vel"),"set",0.0,0.0,0.0);set(brain,"mode",0);set(brain,"phase",0);set(brain,"modeT",0.0);set(brain,"pounce",false);set(brain,"lunge",0.0);return;
    }last=t;
   }
  }catch(Exception e){warn("jump collision",e);}
 }
 public static boolean guardedStrike(Object target,float strength,Object dir,boolean bite){
  try{
   if(opt("blockSpiderAttacksThroughWalls",true)){
    Object spider=get(target,"this$0"),brain=get(spider,"brain");
    // 2.5.1 replaced PlayerTarget with LivingTarget and clearShot with sees.
    // Use the upstream visibility test from the spider's head; strike still owns
    // pet allegiance, damage, shields and bite effects.
    if(brain!=null&&!callB(brain,"sees",invoke(brain,"headPos"),target))return false;
   }
   return callB(target,"strike",strength,dir,bite);
  }catch(Exception e){warn("spider strike (blocked)",e);return false;}
 }
}
