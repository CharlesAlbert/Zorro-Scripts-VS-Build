<#
.SYNOPSIS
  Genere la solution Visual Studio (multi-projets, x86 + x64) pour les strategies Zorro du depot Zorro-Scripts-VS-Build.
.DESCRIPTION
  - Scanne ..\ScriptsSrc\*.cpp ; ecrit ..\VisualStudio\{ZorroStrategies.props, <script>.vcxproj, Zorro-Scripts.sln}.
  - 4 configs Debug/Release x Win32/x64 ; suffixe 64 en x64 (obligatoire Zorro64) ; DLL copiee vers Zorro\Strategy.
  - SDK Zorro via la variable ZorroLocation ; en-tetes additionnels dans ..\Includes (dont CA_BrokerCommands.h).
  - Auto-insere "#include <CA_BrokerCommands.h>" dans les scripts qui utilisent brokerCommand (sauf -NoIncludePatch).
.PARAMETER RepoRoot
  Racine du depot (defaut : dossier parent de ce script).
.PARAMETER SolutionName
  Nom du .sln (defaut : Zorro-Scripts).
.PARAMETER NoIncludePatch
  Ne pas inserer l'include CA_BrokerCommands.h dans les scripts.
.EXAMPLE
  powershell -ExecutionPolicy Bypass -File Tools\Generate-ZorroSolution.ps1
#>
param(
  [string]$RepoRoot = (Split-Path -Parent $PSScriptRoot),
  [string]$SolutionName = 'Zorro-Scripts',
  [switch]$NoIncludePatch
)
$ErrorActionPreference = 'Stop'
$RepoRoot   = (Resolve-Path -LiteralPath $RepoRoot).Path
$ScriptsDir = Join-Path $RepoRoot 'ScriptsSrc'
$VsDir      = Join-Path $RepoRoot 'VisualStudio'
if (-not (Test-Path $ScriptsDir)) { throw "Dossier introuvable : $ScriptsDir" }
New-Item -ItemType Directory -Force -Path $VsDir | Out-Null

# --- Auto-insertion de l'include des brokerCommand nommees -----------------------------------------------------------
if (-not $NoIncludePatch) {
  $inc = '#include <CA_BrokerCommands.h>'
  foreach ($f in Get-ChildItem -LiteralPath $ScriptsDir -File -Filter *.cpp) {
    $c = Get-Content -LiteralPath $f.FullName -Raw
    # Inserer si le script APPELLE brokerCommand ET n'a pas deja un VRAI #include (une mention en commentaire ne compte pas).
    if ($c -match '(?i)brokerCommand\s*\(' -and $c -notmatch '(?im)^[ \t]*#\s*include\s*[<"]CA_BrokerCommands\.h[>"]') {
      if ($c -match '(?im)^[ \t]*#\s*include\s*[<"]zorro\.h[>"].*$') {
        $c = [regex]::Replace($c, '(?im)(^[ \t]*#\s*include\s*[<"]zorro\.h[>"].*$)', "`$1`r`n$inc", 1)
      } else { $c = "$inc`r`n" + $c }
      Set-Content -LiteralPath $f.FullName -Value $c -Encoding UTF8
      Write-Host "  [include] $inc ajoute dans $($f.Name)"
    }
  }
}

function Get-NameGuid([string]$name) {
  $md5 = [System.Security.Cryptography.MD5]::Create()
  $b = $md5.ComputeHash([System.Text.Encoding]::UTF8.GetBytes($name))
  $h = -join ($b | ForEach-Object { $_.ToString('X2') })
  "{$($h.Substring(0,8))-$($h.Substring(8,4))-$($h.Substring(12,4))-$($h.Substring(16,4))-$($h.Substring(20,12))}"
}

$props = @'
<?xml version="1.0" encoding="utf-8"?>
<!-- ZorroStrategies.props - recette commune (x86 Zorro / x64 Zorro64). Source UNIQUE de verite. Importe APRES Microsoft.Cpp.props. -->
<Project xmlns="http://schemas.microsoft.com/developer/msbuild/2003">
  <PropertyGroup Label="ZorroConfig">
    <ZorroLocation Condition="'$(ZorroLocation)'==''">C:\Zorro</ZorroLocation>
    <ZorroStrategyFolder Condition="'$(ZorroStrategyFolder)'==''">Strategy</ZorroStrategyFolder>
    <!-- true (defaut) : avant chaque build, fermer Zorro APRES confirmation (sinon la DLL reste verrouillee). false pour desactiver. -->
    <ZorroAutoClose Condition="'$(ZorroAutoClose)'==''">true</ZorroAutoClose>
  </PropertyGroup>
  <PropertyGroup>
    <OutDir>$(SolutionDir)bin\$(Platform)\$(Configuration)\</OutDir>
    <IntDir>$(SolutionDir)tmp\$(ProjectName)\$(Platform)\$(Configuration)\</IntDir>
    <TargetName>$(ProjectName)</TargetName>
    <TargetName Condition="'$(Platform)'=='x64'">$(ProjectName)64</TargetName>
    <!-- Ordre : MSVC/SDK, puis ..\Includes (en-tetes du projet, dont CA_BrokerCommands.h), puis Zorro EN DERNIER
         (ses en-tetes Lite-C stdio.h/windows.h ne doivent pas masquer le SDK). -->
    <IncludePath>$(VC_IncludePath);$(WindowsSDK_IncludePath);$(SolutionDir)..\Includes;$(ZorroLocation)\include</IncludePath>
  </PropertyGroup>
  <ItemDefinitionGroup>
    <ClCompile>
      <ExceptionHandling>Sync</ExceptionHandling>
      <FloatingPointModel>Strict</FloatingPointModel>
      <TreatWChar_tAsBuiltInType>true</TreatWChar_tAsBuiltInType>
      <PreprocessorDefinitions>_WINDLL;_MBCS;%(PreprocessorDefinitions)</PreprocessorDefinitions>
    </ClCompile>
    <Link>
      <ImportLibrary>$(IntDir)$(TargetName).lib</ImportLibrary>
    </Link>
    <PostBuildEvent>
      <Message>Copie de $(TargetFileName) vers $(ZorroLocation)\$(ZorroStrategyFolder)\</Message>
      <Command>if not exist "$(ZorroLocation)\$(ZorroStrategyFolder)" mkdir "$(ZorroLocation)\$(ZorroStrategyFolder)"
copy /Y "$(TargetPath)" "$(ZorroLocation)\$(ZorroStrategyFolder)\$(TargetFileName)"</Command>
    </PostBuildEvent>
  </ItemDefinitionGroup>
  <!-- PRE-BUILD : fermer Zorro avec confirmation (popup) pour liberer la DLL. Desactivable : ZorroAutoClose=false. -->
  <ItemDefinitionGroup Condition="'$(ZorroAutoClose)'!='false'">
    <PreBuildEvent>
      <Message>Verification de Zorro (fermeture avec confirmation si necessaire)...</Message>
      <Command>powershell -NoProfile -ExecutionPolicy Bypass -File "$(SolutionDir)..\Tools\Close-ZorroIfRunning.ps1"
if errorlevel 1 exit /b 1</Command>
    </PreBuildEvent>
  </ItemDefinitionGroup>
  <ItemDefinitionGroup Condition="'$(Platform)'=='Win32'">
    <ClCompile><PreprocessorDefinitions>WIN32;%(PreprocessorDefinitions)</PreprocessorDefinitions></ClCompile>
  </ItemDefinitionGroup>
  <ItemDefinitionGroup Condition="'$(Configuration)'=='Release'">
    <ClCompile>
      <Optimization>MaxSpeed</Optimization>
      <RuntimeLibrary>MultiThreaded</RuntimeLibrary>
      <FunctionLevelLinking>true</FunctionLevelLinking>
      <IntrinsicFunctions>true</IntrinsicFunctions>
      <PreprocessorDefinitions>NDEBUG;%(PreprocessorDefinitions)</PreprocessorDefinitions>
    </ClCompile>
    <Link>
      <EnableCOMDATFolding>true</EnableCOMDATFolding>
      <OptimizeReferences>true</OptimizeReferences>
      <GenerateDebugInformation>false</GenerateDebugInformation>
    </Link>
  </ItemDefinitionGroup>
  <ItemDefinitionGroup Condition="'$(Configuration)'=='Debug'">
    <ClCompile>
      <Optimization>Disabled</Optimization>
      <RuntimeLibrary>MultiThreadedDebug</RuntimeLibrary>
      <PreprocessorDefinitions>_DEBUG;%(PreprocessorDefinitions)</PreprocessorDefinitions>
    </ClCompile>
    <Link><GenerateDebugInformation>true</GenerateDebugInformation></Link>
  </ItemDefinitionGroup>
  <ItemGroup>
    <ClCompile Include="$(ZorroLocation)\Source\VC++\ZorroDLL.cpp" />
  </ItemGroup>
</Project>
'@
Set-Content -LiteralPath (Join-Path $VsDir 'ZorroStrategies.props') -Value $props -Encoding UTF8

$configs = @('Debug|Win32','Release|Win32','Debug|x64','Release|x64')
$projConfigItems = ($configs | ForEach-Object {
  $c,$p = $_.Split('|')
  "    <ProjectConfiguration Include=`"$_`">`r`n      <Configuration>$c</Configuration>`r`n      <Platform>$p</Platform>`r`n    </ProjectConfiguration>"
}) -join "`r`n"
$cfgGroups = ($configs | ForEach-Object {
  $c,$p = $_.Split('|'); $dbg = ($c -eq 'Debug')
  $x = "  <PropertyGroup Condition=`"'`$(Configuration)|`$(Platform)'=='$_'`" Label=`"Configuration`">`r`n"
  $x += "    <ConfigurationType>DynamicLibrary</ConfigurationType>`r`n"
  $x += "    <UseDebugLibraries>$($dbg.ToString().ToLower())</UseDebugLibraries>`r`n"
  $x += "    <PlatformToolset>`$(DefaultPlatformToolset)</PlatformToolset>`r`n"
  $x += "    <CharacterSet>MultiByte</CharacterSet>`r`n"
  if (-not $dbg) { $x += "    <WholeProgramOptimization>true</WholeProgramOptimization>`r`n" }
  $x += "  </PropertyGroup>"
  $x
}) -join "`r`n"

function New-Vcxproj([string]$name,[string]$guid) {
@"
<?xml version="1.0" encoding="utf-8"?>
<Project DefaultTargets="Build" xmlns="http://schemas.microsoft.com/developer/msbuild/2003">
  <ItemGroup Label="ProjectConfigurations">
$projConfigItems
  </ItemGroup>
  <PropertyGroup Label="Globals">
    <VCProjectVersion>16.0</VCProjectVersion>
    <ProjectGuid>$guid</ProjectGuid>
    <RootNamespace>Strategy</RootNamespace>
    <ProjectName>$name</ProjectName>
    <WindowsTargetPlatformVersion>`$(LatestTargetPlatformVersion)</WindowsTargetPlatformVersion>
  </PropertyGroup>
  <Import Project="`$(VCTargetsPath)\Microsoft.Cpp.Default.props" />
$cfgGroups
  <Import Project="`$(VCTargetsPath)\Microsoft.Cpp.props" />
  <Import Project="ZorroStrategies.props" />
  <ItemGroup>
    <ClCompile Include="..\ScriptsSrc\$name.cpp" />
  </ItemGroup>
  <Import Project="`$(VCTargetsPath)\Microsoft.Cpp.targets" />
</Project>
"@
}

$scripts = Get-ChildItem -LiteralPath $ScriptsDir -File -Filter *.cpp | Sort-Object Name | ForEach-Object { $_.BaseName }
if (-not $scripts) { throw "Aucun script .cpp dans $ScriptsDir" }

$cppType = '{8BC9CEB8-8B4A-11D0-8D11-00A0C91BC942}'
$sln = [System.Collections.Generic.List[string]]::new()
$sln.Add('Microsoft Visual Studio Solution File, Format Version 12.00')
$sln.Add('# Visual Studio Version 17')
$sln.Add('VisualStudioVersion = 17.0.31903.59')
$sln.Add('MinimumVisualStudioVersion = 10.0.40219.1')
foreach ($n in $scripts) {
  $g = Get-NameGuid $n
  (New-Vcxproj $n $g) | Set-Content -LiteralPath (Join-Path $VsDir "$n.vcxproj") -Encoding UTF8
  $sln.Add("Project(`"$cppType`") = `"$n`", `"$n.vcxproj`", `"$g`"")
  $sln.Add('EndProject')
}
$sln.Add('Global')
$sln.Add("`tGlobalSection(SolutionConfigurationPlatforms) = preSolution")
foreach ($c in $configs) { $sln.Add("`t`t$c = $c") }
$sln.Add("`tEndGlobalSection")
$sln.Add("`tGlobalSection(ProjectConfigurationPlatforms) = postSolution")
foreach ($n in $scripts) {
  $g = Get-NameGuid $n
  foreach ($c in $configs) { $sln.Add("`t`t$g.$c.ActiveCfg = $c"); $sln.Add("`t`t$g.$c.Build.0 = $c") }
}
$sln.Add("`tEndGlobalSection")
$sln.Add("`tGlobalSection(SolutionProperties) = preSolution")
$sln.Add("`t`tHideSolutionNode = FALSE")
$sln.Add("`tEndGlobalSection")
$sln.Add('EndGlobal')
Set-Content -LiteralPath (Join-Path $VsDir "$SolutionName.sln") -Value $sln -Encoding UTF8

Write-Host ("OK : {0} projets + ZorroStrategies.props + {1}.sln dans {2}" -f $scripts.Count,$SolutionName,$VsDir)
