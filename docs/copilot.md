# Use Plain Language with Microsoft 365 Copilot Chat

Microsoft documents personal skill uploads for Copilot Chat with Microsoft Copilot (Premium). Application availability and organizational policy determine whether the upload option is available.

Build the upload package in the source project.

```r
source("R/install_skill.R")
build_skill("m365")
```

This produces `dist/plain-language-m365-copilot-0.2.0-alpha.2.zip` for the current alpha version. The archive has `SKILL.md` at its root and includes the plain-language references, Python review and readability scripts, HTML reviewer, JSON schemas and examples. It carries the license and citation metadata as `LICENSE.txt` and `CITATION.txt`, using extensions supported by Microsoft's upload interface. R remains the preferred backend in the local packages.

1. Open [Microsoft 365 Copilot](https://copilot.cloud.microsoft/).
2. Open Plugins, select Add, then Upload. Choose the complete ZIP archive. In some Copilot interfaces, skill uploads are accessible through Agents & Skills or More agents.
3. Select the installed Plain Language skill. Turn off automatic invocation in its settings for the explicit-use workflow.
4. Attach a Markdown document (supported in the work/school Copilot experience) and give the task and audience. A sample request is “Review the attached proposal for researchers unfamiliar with the service.”
5. If Copilot can run the bundled Python script and return files, download `review.html` and open it in a browser. With limited execution or file delivery, use the paired textual proposals and give decisions in the conversation.

The managed sandbox works with files made available in Copilot. It cannot directly process arbitrary files on your laptop. It may produce an HTML file that you can download, depending on the capabilities and permissions of the host. The Python script uses Git only when a Git executable is available. The cloud package does not require Git or R. See [the cloud execution instructions](../references/m365-copilot.md) for the review and finalization flow.

[Microsoft skill authoring and upload guidance](https://learn.microsoft.com/en-us/plugins/build-copilot-chat-skills) · [Skill creation and explicit invocation](https://support.microsoft.com/en-us/microsoft-365-copilot/create-edit-skills-copilot) · [Sandbox-supported file types and tools](https://learn.microsoft.com/en-us/plugins/declarative-agent-skills) · [Supported document attachments](https://support.microsoft.com/en-us/microsoft-365-copilot/file-formats-supported-by-microsoft-365-copilot)

## Validation status

The upload variant follows Microsoft’s documented personal skill mechanism. Tenant upload, native skill invocation, script execution, and sandbox-to-user HTML delivery still require live testing in Copilot Chat. The same Python backend used in the original release can be tested independently with the bundled example. See [validation status](../R-PORT-STATUS.md).
