/+
	Run the official KDL 2 document suite (kdl-org/kdl tests/test_cases).

	Pass the test_cases directory. Failures print the case name and a short diff.
	Exit 0 only when every case matches.
+/
module conformance;

version (KdlUseTgc) import tgc.gcobj;

import kdl;

import std.file : dirEntries, exists, isFile, readText, SpanMode;
import std.path : baseName, buildPath;
import std.stdio : stderr, writeln;
import std.string : endsWith;

int main(string[] args)
{
	if (args.length < 2)
	{
		stderr.writeln("usage: kdl-conformance <kdl-org/kdl/tests/test_cases>");
		return 2;
	}
	auto root = args[1];
	auto inputDir = buildPath(root, "input");
	auto expectedDir = buildPath(root, "expected_kdl");
	if (!exists(inputDir) || !exists(expectedDir))
	{
		stderr.writeln("missing input/ or expected_kdl/ under ", root);
		return 2;
	}

	int failed;
	int passed;
	foreach (entry; dirEntries(inputDir, SpanMode.shallow))
	{
		if (!entry.isFile || !entry.name.endsWith(".kdl"))
			continue;
		auto name = baseName(entry.name);
		auto text = readText(entry.name);
		auto shouldFail = name.endsWith("_fail.kdl");
		bool threw;
		string got;
		try
		{
			auto doc = parseKdl(text, KdlVersion.v2);
			got = writeKdl(doc, KdlVersion.v2, true);
		}
		catch (KdlParseException)
		{
			threw = true;
		}
		if (shouldFail)
		{
			if (!threw)
			{
				failed++;
				stderr.writeln("FAIL ", name, " (expected parse error)");
			}
			else
				passed++;
			continue;
		}
		if (threw)
		{
			failed++;
			stderr.writeln("FAIL ", name, " (parse error)");
			continue;
		}
		auto expectedPath = buildPath(expectedDir, name);
		if (!exists(expectedPath))
		{
			failed++;
			stderr.writeln("FAIL ", name, " (no expected file)");
			continue;
		}
		auto expected = readText(expectedPath);
		if (got != expected)
		{
			failed++;
			stderr.writeln("FAIL ", name);
			stderr.writeln("--- got ---");
			stderr.writeln(got);
			stderr.writeln("--- expected ---");
			stderr.writeln(expected);
		}
		else
			passed++;
	}
	writeln("passed ", passed, " failed ", failed);
	return failed ? 1 : 0;
}
