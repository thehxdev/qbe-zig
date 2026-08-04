const std = @import("std");

pub fn build(b: *std.Build) void {
    const upstream = b.dependency("qbe", .{});

    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const target_os = target.result.os.tag;
    const target_arch = target.result.cpu.arch;

    const module = b.createModule(.{
        .target = target,
        .optimize = optimize,
        .link_libc = true,
    });

    module.addCSourceFiles(.{
        .root = upstream.path("."),
        .files = source_files,
    });

    // This is similar to their Makefile
    const qbe_target: []const u8 = blk: {
        if (target_os.isDarwin()) {
            break :blk switch (target_arch) {
                .aarch64 => "T_arm64_apple",
                else => "T_amd64_apple",
            };
        } else if (target_os == .windows) {
            break :blk "T_amd64_win";
        } else {
            break :blk switch (target_arch) {
                .aarch64 => "T_arm64",
                .riscv64 => "T_rv64",
                else => "T_amd64_sysv",
            };
        }
    };

    // QBE uses a file named `config.h` to read this macro.
    // But I didn't wanted to create a file during the build.
    // So I define the macro here and create an empty `config.h`
    // file later and add it to the include path. Problem solved!
    module.addCMacro("Deftgt", qbe_target);
    const qbe_empty_config = b.addWriteFile("config.h", "");
    module.addIncludePath(qbe_empty_config.getDirectory());

    const exe = b.addExecutable(.{
        .name = "qbe",
        .root_module = module,
    });
    b.installArtifact(exe);

    const run_step = b.step("run", "Run QBE");

    const run_cmd = b.addRunArtifact(exe);
    run_step.dependOn(&run_cmd.step);

    run_cmd.step.dependOn(b.getInstallStep());
    run_cmd.addPassthruArgs();
}

const source_files: []const []const u8 = &.{
    "main.c",
    "util.c",
    "parse.c",
    "abi.c",
    "cfg.c",
    "mem.c",
    "ssa.c",
    "alias.c",
    "load.c",
    "copy.c",
    "fold.c",
    "gvn.c",
    "gcm.c",
    "simpl.c",
    "ifopt.c",
    "live.c",
    "spill.c",
    "rega.c",
    "emit.c",

    "amd64/targ.c",
    "amd64/sysv.c",
    "amd64/isel.c",
    "amd64/emit.c",
    "amd64/winabi.c",

    "arm64/targ.c",
    "arm64/abi.c",
    "arm64/isel.c",
    "arm64/emit.c",

    "rv64/targ.c",
    "rv64/abi.c",
    "rv64/isel.c",
    "rv64/emit.c",
};
