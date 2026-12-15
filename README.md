# POS Print Agent

Cross-platform local print agent for Odoo Community POS. The agent exposes a
small HTTP API compatible with the Community `HWPrinter` flow and a vanilla
JavaScript configuration page.

## Run

```bash
dotnet run --project src/PosPrintAgent
```

Open `http://127.0.0.1:18181`. The first run creates a local API token, which
is persisted in the operating system application-data directory. The agent
supports ESC/POS over TCP (port 9100), Windows RAW spooler queues, and CUPS
queues on Linux/macOS.

Use **Buscar impresoras conectadas** to discover queues registered by the
operating system. Selecting a discovered queue registers it without requiring
the printer name to be typed manually.

The agent deliberately binds to loopback by default. Do not expose the port
to the public internet.

## Windows service

### From the release ZIP (no .NET needed)

Download `pos-print-agent-win-x64.zip` from the latest release, extract it, then
right click `register-windows-service.ps1` > **Run with PowerShell**. The
script asks for administrator rights through UAC, copies the self-contained
agent to `C:\Program Files\POS Print Agent`, registers `PosPrintAgent` as an
automatic Windows Service (restarted on failure), starts it and opens
`http://127.0.0.1:18181`. Running it again updates the program and keeps the
token and printers. To remove the service, run `uninstall-windows.ps1`.

### From source

Run PowerShell as a normal user from this directory. The script requests
administrator privileges through UAC, publishes the application, registers
`PosPrintAgent` as an automatic Windows Service, and starts it:

```powershell
Set-ExecutionPolicy -Scope Process Bypass
.\install-windows.ps1
```

The configuration page is served by ASP.NET Core static files at
`http://127.0.0.1:18181`. It is vanilla JavaScript, not Razor: this keeps the
configuration UI independent of server-side rendering while remaining part of
the same executable. To remove the service, run `.\uninstall-windows.ps1`.

## GitHub artifacts

The GitHub Actions workflows create one self-contained ZIP per runtime:

- `pos-print-agent-win-x64.zip`
- `pos-print-agent-linux-x64.zip`
- `pos-print-agent-osx-arm64.zip`

The release workflow attaches all three ZIP files to tags matching `v*`.
