files(
    name="root_files",
    sources=["index.html", "vite.config.ts", "tsconfig.json"],
)

package_json(
    name="web",
    dependencies=[":root_files", "./src:tsx_sources"],
    scripts=[
        node_run_script(entry_point="dev"),
        node_build_script(entry_point="build", output_directories=["dist"]),
    ],
)
