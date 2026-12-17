    # Load WebView2 DLL
    function Get-WebView2Assemblies {

        $LibFolder = "$($env:LOCALAPPDATA)\narojilstudio\WebView2"

        if (Test-Path "$LibFolder\Microsoft.Web.WebView2.WinForms.dll") {
            return $LibFolder
        }

        New-Item -ItemType Directory -Path $LibFolder -Force | Out-Null

        $NuGetPackage = Join-Path $env:TEMP "Microsoft.Web.WebView2.nupkg.zip"

        Write-Host "Downloading WebView2 SDK..."

        $ProgressWindow = {
                Param($hash2)
                $form = New-Object System.Windows.Forms.Form;
                $form.Text = 'Setup Dwebplorer';
                $form.Size = New-Object System.Drawing.Size(300,150);
                $form.StartPosition = 'CenterScreen';
                $form.TopMost = $true
                $form.Icon = $hash2.Icon
                $form.FormBorderStyle = [System.Windows.Forms.FormBorderStyle]::None
                $form.Add_Shown({
                    $form.Activate()
                })            
                $label = New-Object System.Windows.Forms.Label;
                $label.Text = 'Setup Dwebplorer ...';
                $label.Size = New-Object System.Drawing.Size(120,40);
                $label.Location = New-Object System.Drawing.Point(80,60);
                $form.Controls.Add($label);
                $hash2.Form = $form
                [void]$form.ShowDialog()              
        }

        $hash2 = [HashTable]::Synchronized(@{})
        $hash2.Form = $null  
        $hash2.Icon = $hash.Icon  
        $RunspacePool = [RunspaceFactory]::CreateRunspacePool()
        $RunspacePool.ApartmentState = "STA"
        $RunspacePool.Open()
        $Job = [powershell]::Create().AddScript($ProgressWindow).AddArgument($hash2)
        $Job.RunspacePool = $RunspacePool
        $null = $Job.BeginInvoke()  
        
        # Disable progress bars to speed up download
        $ProgressPreference = 'SilentlyContinue'

        Invoke-WebRequest `
            -Uri "https://www.nuget.org/api/v2/package/Microsoft.Web.WebView2" `
            -OutFile $NuGetPackage

        Expand-Archive `
            -Path $NuGetPackage `
            -DestinationPath "$env:TEMP\WebView2SDK" `
            -Force

        $Source = Get-ChildItem `
            "$env:TEMP\WebView2SDK\lib" `
            -Recurse `
            -Filter "Microsoft.Web.WebView2*.dll"

        foreach ($dll in $Source) {
            Copy-Item $dll.FullName $LibFolder -Force
        }

        $architecture = [System.Runtime.InteropServices.RuntimeInformation]::OSArchitecture
        $arch = switch ($architecture) {
            "X64"  { "x64" }
            "X86"  { "x86" }
            "Arm"  { "arm" }
            "Arm64" { "arm64" }
            Default { "unknown" }
        }
        
        Write-Host $architecture

        $Source = Get-ChildItem `
            "$env:TEMP\WebView2SDK\runtimes\win-$arch\native" `
            -Recurse `
            -Filter "WebView2Loader.dll"

        foreach ($dll in $Source) {
            Copy-Item $dll.FullName $LibFolder -Force
        }
        
        $hash2.Form.Close()
        $Job.Dispose()
        $RunspacePool.Close()
        $RunspacePool.Dispose()

        return $LibFolder
    }

    $WebView2Folder = Get-WebView2Assemblies
    
    pause