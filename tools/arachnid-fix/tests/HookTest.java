package adventureplus.arachnidfix;
import java.util.*;
public class HookTest {
 static final class V {double x,y,z;V(double x,double y,double z){set(x,y,z);}V set(double x,double y,double z){this.x=x;this.y=y;this.z=z;return this;}}
 static final class Species { boolean jumper=true; }
 static final class Box {double f_82288_=1,f_82289_=0,f_82290_=0,f_82291_=2,f_82292_=3,f_82293_=1;}
 static final class World { boolean wall=true; List<Box> boxes(int x,int y,int z){return wall&&x==1&&y>=0&&y<3&&z==0?List.of(new Box()):List.of();}}
 static final class Brain {Species species=new Species(); V pos=new V(0.4,1.5,.5),vel=new V(1,0,0); World w=new World(); double hStand=.5,modeT=1,lunge=1; int mode=1,phase=2;boolean pounce=true;boolean visible=true; V headPos(){return pos;} boolean sees(V from,Target t){return visible;}}
 static final class Spider { Brain brain=new Brain(); boolean eventSpider=true; }
 static final class Target {Spider this$0=new Spider();int attacks; boolean strike(float a,Object d,boolean b){attacks++;return true;}}
 static void check(boolean condition,String msg){if(!condition)throw new AssertionError(msg);System.out.println("PASS: "+msg);}
 public static void main(String[] args){
  check(Hooks.select(List.of("a","b","c"),true).size()==1,"one selected from three players");
  check(Hooks.select(List.of("a","b","c"),false).size()==3,"opt-out preserves selection");
  check(Hooks.capGroup(6)==3,"group cap");
  check(Hooks.spiderRange(48,new Spider())==144,"event spider acquisition range");
  Spider ordinary=new Spider();ordinary.eventSpider=false;
  check(Hooks.spiderRange(48,ordinary)==48,"natural spider acquisition unchanged");
  check(Hooks.despawnSquared(9216)==168*168,"event despawn distance extended");
  Brain b=new Brain();Hooks.beginJump(b);b.pos.set(2.5,1.5,.5);Hooks.finishJump(b);
  check(b.pos.x<1&&b.mode==0&&b.phase==0,"swept motion stopped before wall");
  Brain clear=new Brain();clear.w.wall=false;Hooks.beginJump(clear);clear.pos.set(2.5,1.5,.5);Hooks.finishJump(clear);
  check(clear.pos.x==2.5&&clear.mode==1,"unobstructed jump retained");
  Target t=new Target();t.this$0.brain.visible=false;check(!Hooks.guardedStrike(t,4f,new Object(),true)&&t.attacks==0,"blocked bite through wall");
  t.this$0.brain.visible=true;check(Hooks.guardedStrike(t,4f,new Object(),true)&&t.attacks==1,"visible bite retained");
 }
}
