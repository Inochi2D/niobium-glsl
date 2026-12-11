module cmake_build;
import redub.plugin.api;

class CMakeBuildPlugin : RedubPlugin {
    void postBuild() { }
    extern(C) ref RedubPluginStatus preGenerate(RedubPluginData input, out RedubPluginData output, const ref string[] args, ref return RedubPluginStatus status) { return status; }
    extern(C) ref RedubPluginStatus postGenerate(RedubPluginData input, out RedubPluginData output, const ref string[] args, ref return RedubPluginStatus status) {
    	import std.format;
		import std.process;
		import std.file;
		import std.path;
		import std.parallelism;
		import std.conv : text;
		import std.stdio : writefln;
		import std.array : replace, join;

		if (args.length < 2)
			return status = RedubPluginStatus(RedubPluginExitCode.error, "Usage: <source folder> <output folder> <cmake args...>");

		// NOTE:	Dub prefixes a / to the paths, so replace "//" with "/" so we don't get an accidental
		//			case of having 2 paths in one string.
		string inFolder = buildPath(args[0].replace("//", "/"));
		string buildFolder = buildPath(inFolder, "build/");
		string outFolder;
		if (args[1].length > 0)
			outFolder = buildPath(args[1].replace("//", "/"));

		const(string)[] cmakeArgs = [];
		if (args.length > 2)
			cmakeArgs = args[2..$];

		// Ensure valid CMake directory.
		if(!std.file.exists(inFolder))
			return status = RedubPluginStatus(RedubPluginExitCode.error, "%s does not exist.".format(inFolder));
		if (!std.file.exists(buildPath(inFolder, "CMakeLists.txt")))
			return status = RedubPluginStatus(RedubPluginExitCode.error, "%s is not a CMake project!".format(inFolder));

		// Ensure build directory exists.
		if(!std.file.exists(buildFolder))
			std.file.mkdirRecurse(buildFolder);

		// Ensure output directory exists.
		if (outFolder.length > 0) {
			if(!std.file.exists(outFolder))
				std.file.mkdirRecurse(outFolder);
		}

		//---------------------------------------------------------------//
		//                     	  Configure Project
		//---------------------------------------------------------------//

		auto cfgShellCmd = ["cmake", inFolder, 
			"-G", "Ninja", 
			"-DCMAKE_BUILD_TYPE=Release",
			] ~ cmakeArgs;

		// Add install directory.
		if (outFolder.length > 0) {
			cfgShellCmd ~= "-DCMAKE_INSTALL_PREFIX="~escapeShellFileName(outFolder)~"";
		}

		writefln("%s", cfgShellCmd.join(" "));

		// Configure the build
		Pid configurePid = spawnShell(escapeShellCommand(cfgShellCmd), 
			null, 
			Config.none, 
			buildFolder
		);

		auto configResult = wait(configurePid);
		if (configResult != 0)
			return status = RedubPluginStatus(RedubPluginExitCode.error, "Configuring build failed...");
		

		//---------------------------------------------------------------//
		//                     		 Build Project
		//---------------------------------------------------------------//

		writefln("Building %s with %s threads...", input.targetName, totalCPUs);

		// Prepare potential install command.
		auto buildShellCmd = ["ninja", "-j", totalCPUs.text];
		if (outFolder.length > 0) {
			buildShellCmd ~= "install";
		}

		writefln("%s", buildShellCmd.join(" "));

		// Build the project.
		Pid buildPid = spawnShell(escapeShellCommand(buildShellCmd), null, Config.none, buildFolder);
		auto buildResult = wait(buildPid);
		if (buildResult != 0)
			return status = RedubPluginStatus(RedubPluginExitCode.error, "Compiling failed...");

		output = input;
		return status = RedubPluginStatus(RedubPluginExitCode.success, "Built %s to %s".format(input.targetName, output.outputDirectory));
    }
}

mixin PluginEntrypoint!(CMakeBuildPlugin);