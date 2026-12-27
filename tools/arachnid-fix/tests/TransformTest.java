import java.nio.file.*;
import java.util.*;
import java.util.jar.*;
import javax.script.*;
import org.openjdk.nashorn.api.scripting.JSObject;
import org.objectweb.asm.*;
import org.objectweb.asm.tree.*;
import org.objectweb.asm.tree.analysis.*;

/** Executes the shipped coremod against the actual downloaded ARACHNID class files. */
public class TransformTest {
 static ScriptEngine engine;
 static ClassNode read(JarFile jar,String name)throws Exception {
  var entry=jar.getJarEntry(name.replace('.','/')+".class");
  if(entry==null)throw new IllegalArgumentException("Missing class "+name);
  var c=new ClassNode();new ClassReader(jar.getInputStream(entry)).accept(c,0);return c;
 }
 static void require(boolean b,String message){if(!b)throw new AssertionError(message);}
 static void field(ClassNode c,String name,String desc){require(c.fields.stream().anyMatch(f->f.name.equals(name)&&f.desc.equals(desc)),c.name+" field "+name+desc);}
 static void method(ClassNode c,String name,String desc){require(c.methods.stream().anyMatch(m->m.name.equals(name)&&m.desc.equals(desc)),c.name+" method "+name+desc);}
 public static void main(String[] args)throws Exception {
  engine=new ScriptEngineManager().getEngineByName("nashorn");require(engine!=null,"Nashorn available");
  engine.eval(Files.readString(Path.of(args[0])));
  Map<?,?> transforms=(Map<?,?>)engine.eval("initializeCoreMod()");int hooks=0;
  try(var jar=new JarFile(args[1])) {
   String prefix="com.thesmiley7.arachnid.";
   var spider=read(jar,prefix+"entity.SpiderEntity");field(spider,"eventSpider","Z");field(spider,"brain","Lcom/thesmiley7/arachnid/brain/SpiderBrain;");
   var snake=read(jar,prefix+"entity.SnakeEntity");field(snake,"eventSnake","Z");
   var brain=read(jar,prefix+"brain.SpiderBrain");
   for(String f:List.of("hStand","lurkRange","modeT","lunge"))field(brain,f,"D");
   for(String f:List.of("mode","phase"))field(brain,f,"I");field(brain,"pounce","Z");
   for(String f:List.of("pos","vel"))field(brain,f,"Lorg/joml/Vector3d;");
   field(brain,"w","Lcom/thesmiley7/arachnid/world/WorldQuery;");field(brain,"species","Lcom/thesmiley7/arachnid/common/Species;");
   method(brain,"headPos","()Lorg/joml/Vector3d;");method(brain,"sees","(Lorg/joml/Vector3d;Lcom/thesmiley7/arachnid/brain/SpiderBrain$Target;)Z");
   field(read(jar,prefix+"entity.SpiderEntity$LivingTarget"),"this$0","Lcom/thesmiley7/arachnid/entity/SpiderEntity;");
   System.out.println("PASS: 2.5.1 reflective fields and visibility signatures exist");
   for(var item:transforms.entrySet()) {
    Map<?,?> t=(Map<?,?>)item.getValue();String name=(String)((Map<?,?>)t.get("target")).get("name");
    var c=read(jar,name);((JSObject)t.get("transformer")).call(null,c);
    int count=0;
    for(var m:c.methods) {
     new Analyzer<BasicValue>(new BasicVerifier()).analyze(c.name,m);
     for(var insn:m.instructions)if(insn instanceof MethodInsnNode call&&call.owner.equals("adventureplus/arachnidfix/Hooks"))count++;
    }
    require(count>0,"hooks added: "+name);hooks+=count;
    var writer=new ClassWriter(ClassWriter.COMPUTE_MAXS);c.accept(writer);new ClassReader(writer.toByteArray());
    System.out.println("PASS: real ASM transformation and stack analysis: "+name+" ("+count+" hooks)");
   }
   require(hooks==16,"16 hook sites expected, got "+hooks);
   Map<?,?> t=(Map<?,?>)transforms.get("adventureplus_events");
   var broken=read(jar,prefix+"events.SpiderEvents");broken.methods.stream().filter(m->m.name.equals("findSpot")).forEach(m->m.name="unsupportedSignature");
   boolean rejected=false;try{((JSObject)t.get("transformer")).call(null,broken);}catch(Exception expected){rejected=true;}
   require(rejected,"changed method must be rejected");System.out.println("PASS: unsupported method signature rejected");
  }
  System.out.println("PASS: five actual class targets; 16 hooks; bytecode stack analysis; ABI guard");
 }
}
