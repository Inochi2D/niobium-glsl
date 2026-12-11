module setup_deps;
import redub.plugin.api;

class SetupDepsPlugin : RedubPlugin {
	void postBuild() { }
    extern(C) ref RedubPluginStatus postGenerate(RedubPluginData input, out RedubPluginData output, const ref string[] args, ref return RedubPluginStatus status) { return status; }
    extern(C) ref RedubPluginStatus preGenerate(RedubPluginData input, out RedubPluginData output, const ref string[] args, ref return RedubPluginStatus status) {
    	import std.format;
		import std.process;
		import std.file;
		import std.path;
		import std.parallelism;
		import std.conv : text;
		import std.stdio : writefln;
		import std.array : replace, join;

		if (args.length < 1)
			return status = RedubPluginStatus(RedubPluginExitCode.error, "Usage: <source folder>");

		string rootFolder = buildPath(args[0].replace("//", "/"));

		//---------------------------------------------------------------//
		//                     	  Configure Project
		//---------------------------------------------------------------//

		auto cfgShellCmd = ["python3", "update_glslang_sources.py"];
		writefln("%s", cfgShellCmd.join(" "));

		// Configure the build
		Pid configurePid = spawnShell(escapeShellCommand(cfgShellCmd), 
			null, 
			Config.none, 
			rootFolder
		);

		auto configResult = wait(configurePid);
		if (configResult != 0)
			return status = RedubPluginStatus(RedubPluginExitCode.error, "Configuring build failed...");
		
		output = input;
		return status = RedubPluginStatus(RedubPluginExitCode.success, "Built %s to %s".format(input.targetName, output.outputDirectory));
    }
}

mixin PluginEntrypoint!(SetupDepsPlugin);