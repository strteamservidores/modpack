import javax.tools.ToolProvider;
public class Compile {
 public static void main(String[] args) {var c=ToolProvider.getSystemJavaCompiler(); if(c==null) throw new IllegalStateException("JDK compiler unavailable"); System.exit(c.run(null,null,null,args));}
}
