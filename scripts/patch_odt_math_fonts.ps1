param (
    [string]$OdtPath
)

if (-not (Test-Path $OdtPath)) {
    Write-Error "File not found: $OdtPath"
    exit 1
}

$absolutePath = (Get-Item $OdtPath).FullName

# Load ZipArchive assembly
Add-Type -AssemblyName System.IO.Compression

$stream = $null
$archive = $null
try {
    # Open FileStream and ZipArchive in Update mode
    $stream = New-Object System.IO.FileStream($absolutePath, [System.IO.FileMode]::Open, [System.IO.FileAccess]::ReadWrite)
    $archive = New-Object System.IO.Compression.ZipArchive($stream, [System.IO.Compression.ZipArchiveMode]::Update)
    
    # Find all Formula-* directories by checking entry names
    $formulaDirs = $archive.Entries | 
        Where-Object { $_.FullName -like "Formula-*" } | 
        ForEach-Object { $_.FullName.Split('/')[0] } | 
        Select-Object -Unique
        
    if ($formulaDirs.Count -eq 0) {
        Write-Host "No Formula-* directories found in ODT file. No equations patched."
        $archive.Dispose()
        $stream.Dispose()
        exit 0
    }
    
    Write-Host "Found $($formulaDirs.Count) formulas to patch."
    $patchedCount = 0
    
    $fonts = @(
        "FontNameVariables",
        "FontNameFunctions",
        "FontNameNumbers",
        "FontNameText",
        "FontNameSerif",
        "FontNameSans",
        "FontNameFixed"
    )

    foreach ($fDir in $formulaDirs) {
        $settingsEntryName = "$fDir/settings.xml"
        $entry = $archive.GetEntry($settingsEntryName)
        
        $xmlContent = ""
        if ($entry -eq $null) {
            # Create a default settings.xml
            $xmlContent = @"
<?xml version="1.0" encoding="utf-8"?>
<office:document-settings xmlns:office="urn:oasis:names:tc:opendocument:xmlns:office:1.0" xmlns:xlink="http://www.w3.org/1999/xlink" xmlns:config="urn:oasis:names:tc:opendocument:xmlns:config:1.0" xmlns:ooo="http://openoffice.org/2004/office" office:version="1.3">
  <office:settings>
    <config:config-item-set config:name="ooo:configuration-settings">
      <config:config-item config:name="IsTextMode" config:type="boolean">false</config:config-item>
      <config:config-item config:name="BaseFontHeight" config:type="short">12</config:config-item>
    </config:config-item-set>
  </office:settings>
</office:document-settings>
"@
        } else {
            # Read existing settings.xml
            $streamEntry = $entry.Open()
            $reader = New-Object System.IO.StreamReader($streamEntry)
            $xmlContent = $reader.ReadToEnd()
            $reader.Close()
            $streamEntry.Close()
        }
        
        # Load as XML
        [xml]$xml = New-Object System.Xml.XmlDocument
        $xml.LoadXml($xmlContent)
        
        # Create namespace manager and add namespaces
        $nsManager = New-Object System.Xml.XmlNamespaceManager($xml.NameTable)
        $nsManager.AddNamespace("office", "urn:oasis:names:tc:opendocument:xmlns:office:1.0")
        $nsManager.AddNamespace("config", "urn:oasis:names:tc:opendocument:xmlns:config:1.0")
        $nsManager.AddNamespace("ooo", "http://openoffice.org/2004/office")
        
        $configSet = $xml.SelectSingleNode("//config:config-item-set[@config:name='ooo:configuration-settings']", $nsManager)
        
        if ($configSet -ne $null) {
            # 1. Update/Add FontName properties
            foreach ($fontName in $fonts) {
                # Find existing child config-item with matching name attribute
                $existing = $null
                foreach ($child in $configSet.ChildNodes) {
                    if ($child.LocalName -eq "config-item" -and $child.Attributes["name"] -ne $null -and $child.Attributes["name"].Value -eq $fontName) {
                        $existing = $child
                        break
                    }
                }
                
                if ($existing -ne $null) {
                    $existing.InnerText = "Cambria Math"
                } else {
                    $newElem = $xml.CreateElement("config", "config-item", "urn:oasis:names:tc:opendocument:xmlns:config:1.0")
                    
                    $nameAttr = $xml.CreateAttribute("config", "name", "urn:oasis:names:tc:opendocument:xmlns:config:1.0")
                    $nameAttr.Value = $fontName
                    $newElem.Attributes.Append($nameAttr) > $null
                    
                    $typeAttr = $xml.CreateAttribute("config", "type", "urn:oasis:names:tc:opendocument:xmlns:config:1.0")
                    $typeAttr.Value = "string"
                    $newElem.Attributes.Append($typeAttr) > $null
                    
                    $newElem.InnerText = "Cambria Math"
                    $configSet.AppendChild($newElem) > $null
                }
            }
            
            # 2. Update/Add BaseFontHeight property (short: 12)
            $existingHeight = $null
            foreach ($child in $configSet.ChildNodes) {
                if ($child.LocalName -eq "config-item" -and $child.Attributes["name"] -ne $null -and $child.Attributes["name"].Value -eq "BaseFontHeight") {
                    $existingHeight = $child
                    break
                }
            }
            
            if ($existingHeight -ne $null) {
                $existingHeight.InnerText = "12"
            } else {
                $newElem = $xml.CreateElement("config", "config-item", "urn:oasis:names:tc:opendocument:xmlns:config:1.0")
                
                $nameAttr = $xml.CreateAttribute("config", "name", "urn:oasis:names:tc:opendocument:xmlns:config:1.0")
                $nameAttr.Value = "BaseFontHeight"
                $newElem.Attributes.Append($nameAttr) > $null
                
                $typeAttr = $xml.CreateAttribute("config", "type", "urn:oasis:names:tc:opendocument:xmlns:config:1.0")
                $typeAttr.Value = "short"
                $newElem.Attributes.Append($typeAttr) > $null
                
                $newElem.InnerText = "12"
                $configSet.AppendChild($newElem) > $null
            }
            
            # 3. Update/Add IsTextMode property (boolean: false)
            $existingTextMode = $null
            foreach ($child in $configSet.ChildNodes) {
                if ($child.LocalName -eq "config-item" -and $child.Attributes["name"] -ne $null -and $child.Attributes["name"].Value -eq "IsTextMode") {
                    $existingTextMode = $child
                    break
                }
            }
            
            if ($existingTextMode -ne $null) {
                $existingTextMode.InnerText = "false"
            } else {
                $newElem = $xml.CreateElement("config", "config-item", "urn:oasis:names:tc:opendocument:xmlns:config:1.0")
                
                $nameAttr = $xml.CreateAttribute("config", "name", "urn:oasis:names:tc:opendocument:xmlns:config:1.0")
                $nameAttr.Value = "IsTextMode"
                $newElem.Attributes.Append($nameAttr) > $null
                
                $typeAttr = $xml.CreateAttribute("config", "type", "urn:oasis:names:tc:opendocument:xmlns:config:1.0")
                $typeAttr.Value = "boolean"
                $newElem.Attributes.Append($typeAttr) > $null
                
                $newElem.InnerText = "false"
                $configSet.AppendChild($newElem) > $null
            }
            
            # To replace entry content in ZipArchive, delete old entry and recreate it
            if ($entry -ne $null) {
                $entry.Delete()
            }
            $entry = $archive.CreateEntry($settingsEntryName)
            $streamEntry = $entry.Open()
            
            # Use UTF-8 writer without BOM
            $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
            $writer = New-Object System.IO.StreamWriter($streamEntry, $utf8NoBom)
            $xml.Save($writer)
            $writer.Close()
            $streamEntry.Close()
            $patchedCount++
        }
    }
    
    $archive.Dispose()
    $stream.Dispose()
    Write-Host "Successfully patched $patchedCount formula settings to Cambria Math in $OdtPath!"
    
} catch {
    if ($archive -ne $null) { $archive.Dispose() }
    if ($stream -ne $null) { $stream.Dispose() }
    Write-Error "Error during patching: $_"
    exit 1
}
