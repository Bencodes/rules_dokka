"""Versioned HTML publications shared by single- and multi-module targets."""

VERSIONING_ATTRS = {
    "module_version": attr.string(doc = "Displayed module or publication version."),
    "older_versions": attr.label_list(
        doc = "Versioned HTML trees or filegroups of trees. Enables versioning.",
    ),
    "versioning": attr.bool(
        doc = "Enable Dokka versioning even for the first release.",
    ),
}

def publication(ctx, toolchain, settings, plugin_jars, output_format = "html"):
    """Resolves versioning for a final publication.

    Args:
        ctx: Documentation target's rule context.
        toolchain: Selected Dokka toolchain.
        settings: Resolved Dokka settings.
        plugin_jars: Format and custom plugin jars.
        output_format: Selected documentation format.

    Returns:
        A struct with the final plugin jars, manifest fields and historical input trees.
    """
    fields = {}
    if ctx.attr.module_version:
        fields["moduleVersion"] = ctx.attr.module_version
    if not (ctx.attr.versioning or ctx.attr.older_versions):
        return struct(fields = fields, plugins = plugin_jars, history = [])

    if output_format != "html":
        fail("Dokka versioning requires HTML output.")
    if not ctx.attr.module_version:
        fail("Dokka versioning requires module_version.")
    if not toolchain.versioning_plugins.to_list():
        fail("The selected Dokka toolchain does not provide versioning_plugins.")
    if "org.jetbrains.dokka.versioning.VersioningPlugin" in settings.plugins_configuration:
        fail("Remove the manual VersioningPlugin configuration when using Dokka versioning.")

    history = []
    for target in ctx.attr.older_versions:
        files = target[DefaultInfo].files.to_list()
        if not files or not all([file.is_directory for file in files]):
            fail("older_versions requires Dokka output directories, got {}.".format(target.label))
        history.extend(files)

    # The runner checks version.json inside each tree before handing paths to Dokka.
    fields["olderVersions"] = [directory.path for directory in history]
    return struct(
        fields = fields,
        plugins = depset(transitive = [plugin_jars, toolchain.versioning_plugins]),
        history = history,
    )
