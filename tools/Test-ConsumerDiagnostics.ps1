# Copyright (C) 2026 Bathur.
# Licensed under GPL-3.0-only with the Rider/ReSharper host linking permission.
# See LICENSE and LICENSING.md in the public source root.

param(
    [Parameter(Mandatory = $true)][string] $RiderHome,
    [Parameter(Mandatory = $true)][string] $BackendPath
)

$ErrorActionPreference = 'Stop'
$diagnosticTestAssemblies = [IO.Path]::Combine($RiderHome, 'lib', 'ReSharperHost')
[AppDomain]::CurrentDomain.add_AssemblyResolve({
    param($sender, $eventArgs)
    # Keep resolution free of PowerShell cmdlets: module autoload can recurse into AssemblyResolve.
    $dependencyFile = [IO.Path]::Combine($diagnosticTestAssemblies, ([Reflection.AssemblyName]::new($eventArgs.Name)).Name + '.dll')
    if ([IO.File]::Exists($dependencyFile)) { return [Reflection.Assembly]::LoadFrom($dependencyFile) }
    return $null
})

$backend = [Reflection.Assembly]::LoadFrom([IO.Path]::GetFullPath($BackendPath))
$cppServices = [Reflection.Assembly]::LoadFrom([IO.Path]::Combine($diagnosticTestAssemblies, 'JetBrains.ReSharper.Feature.Services.Cpp.dll'))
$engineType = $backend.GetType('Bathur.ReSharperMcpToolset.CppSemanticEngine', $true)
$staticFlags = [Reflection.BindingFlags]'NonPublic,Static'
$instanceFlags = [Reflection.BindingFlags]'NonPublic,Instance'

# No total is available until the query actually ran. The frontend omits it using this flag.
foreach ($case in @(
    @('SearchFailure', 'not_indexed', 'empty_cpp_index'),
    @('ReferencesFailure', 'ambiguous', 'ambiguous_target'),
    @('BaseTypesFailure', 'unsupported', 'target_is_not_type'),
    @('RelatedSymbolsFailure', 'not_found', 'symbol_not_found'),
    @('FileOutlineFailure', 'not_indexed', 'primary_psi_file_not_available')
)) {
    $failureArgs = if ($case[0] -eq 'FileOutlineFailure') {
        @($case[1], 'example.cpp', $case[2], 'test', 3)
    } else {
        @($case[1], $case[2], 'test', 3)
    }
    $response = $engineType.GetMethod($case[0], $staticFlags).Invoke($null, $failureArgs)
    if ($response.Status -cne $case[1] -or $response.Page.HasTotalMappedCount -or
        $response.Page.Offset -ne 3 -or $response.Page.ReturnedCount -ne 0 -or
        $response.Page.HasMore -or $response.Diagnostics[0].Code -cne $case[2]) {
        throw "Unexecuted query must retain its status and omit the total: $($case[0])."
    }
}

# Different messages or compiler IDs at one span can straddle a stateless page boundary.
$diagnosticsType = $backend.GetType('Bathur.ReSharperMcpToolset.CppDiagnosticsEngine', $true)
$orderFindings = $diagnosticsType.GetMethod('OrderFindings', $staticFlags)
$rankType = $orderFindings.GetParameters()[0].ParameterType.GetGenericArguments()[0]
$severityType = $rankType.GetProperty('Severity').PropertyType
$warning = [Enum]::Parse($severityType, 'WARNING')
$rangeType = $backend.GetType('Bathur.ReSharperMcpToolset.Protocol.CppDiagnosticRange', $true)
$findingType = $backend.GetType('Bathur.ReSharperMcpToolset.Protocol.CppDiagnosticFinding', $true)
$range = [Activator]::CreateInstance($rangeType, [object[]]@('example.cpp', 1, 1, 1, 2, $true))
$ranked = [Array]::CreateInstance($rankType, 3)
$index = 0
foreach ($pair in @(@('Beta', 'X'), @('Alpha', 'Y'), @('Alpha', 'X'))) {
    $finding = [Activator]::CreateInstance($findingType, [object[]]@(
        'warning', 'test', [string[]]@($pair[1]), 'Type', $pair[0], 'Stage', $range))
    $ranked.SetValue([Activator]::CreateInstance($rankType, [object[]]@($finding, $warning)), $index++)
}
foreach ($iteration in 1..2) {
    $ordered = $orderFindings.Invoke($null, [object[]]@(,$ranked))
    if (($ordered.Message -join ',') -cne 'Alpha,Alpha,Beta' -or
        $ordered[0].CompilerIds[0] -cne 'X' -or $ordered[1].CompilerIds[0] -cne 'Y') {
        throw 'Tied findings must have stable order across daemon runs.'
    }
    [Array]::Reverse($ranked)
}

$messageMethod = $engineType.GetMethod('UnsupportedReferencesMessage', $staticFlags)
$assetMessage = $messageMethod.Invoke($null, [object[]]@(7, 0))
if ($assetMessage -ne '7 Unreal asset reference(s) are not included in these source results.') {
    throw 'Asset omissions must produce one concise, actionable sentence.'
}
$otherMessage = $messageMethod.Invoke($null, [object[]]@(0, 2))
$mixedMessage = $messageMethod.Invoke($null, [object[]]@(7, 2))
if ($otherMessage.Contains('Unreal') -or -not $otherMessage.Contains('2 unsupported') -or
    -not $mixedMessage.Contains('7 Unreal') -or -not $mixedMessage.Contains('2 unsupported')) {
    throw 'Unsupported reference categories were lost or mislabeled.'
}

$relationMethod = $engineType.GetMethod('RelatedSymbolRelation', $staticFlags)
foreach ($case in @(
    @($true, $true, 'direct'), @($true, $false, 'direct'),
    @($false, $true, 'indirect'), @($false, $false, 'unknown')
)) {
    if ($relationMethod.Invoke($null, [object[]]@($case[0], $case[1])) -ne $case[2]) {
        throw 'Unverified direct relationships must not be reported as indirect.'
    }
}

# Invoke the production classifier with the locked SDK's actual element kinds.
# The proxy supplies only GetElementType; this does not construct or validate real C++ PSI.
Add-Type -TypeDefinition @'
using System;
using System.Reflection;

public class ConsumerDiagnosticsDeclaredElementProxy : DispatchProxy
{
    public object ElementType { get; set; }
    public object Symbols { get; set; }
    public object FileLocation { get; set; }
    public Exception MappingFailure { get; set; }
    public object Specifiers { get; set; }
    public string LineText { get; set; }
    public int LineReads { get; private set; }

    protected override object Invoke(MethodInfo method, object[] arguments)
    {
        if (method.Name == "GetElementType" && arguments.Length == 0)
            return ElementType;
        if (method.Name == "GetSymbols" && Symbols != null)
            return Symbols;
        if (method.Name == "get_PureVirtualSpecifiers" && Specifiers != null)
            return Specifiers;
        if (method.Name == "GetLineText" && LineText != null)
        {
            ++LineReads;
            return LineText;
        }
        if (method.Name == "get_ContainingFile" && FileLocation != null)
            return FileLocation;
        if (method.Name == "LocateDocumentRange" && FileLocation != null)
        {
            if (MappingFailure != null) throw MappingFailure;
            return Activator.CreateInstance(method.ReturnType);
        }
        if (method.Name == "LocateTextOffset" && FileLocation != null)
            return -1;

        throw new InvalidOperationException("Unexpected declared-element call: " + method.Name);
    }
}
'@
$normalizeKindMethod = $engineType.GetMethod('NormalizeKind', $staticFlags)
$declaredElementType = $normalizeKindMethod.GetParameters()[0].ParameterType
$kindElement = [Reflection.DispatchProxy]::Create($declaredElementType, [ConsumerDiagnosticsDeclaredElementProxy])
$kindProxy = [ConsumerDiagnosticsDeclaredElementProxy]$kindElement
$cppPsi = [Reflection.Assembly]::LoadFrom([IO.Path]::Combine($diagnosticTestAssemblies, 'JetBrains.ReSharper.Cpp.dll'))
# The plugin component must not activate where the host's C++ service zones are disabled.
$component = $backend.GetType('Bathur.ReSharperMcpToolset.ReSharperCppSemanticComponent', $true)
$zoneMarker = $backend.GetType($component.Namespace + '.ZoneMarker', $true)
$hostMarker = $cppPsi.GetType('JetBrains.ReSharper.Psi.Cpp.ZoneMarker', $true)
$serviceMarker = $cppServices.GetType('JetBrains.ReSharper.Feature.Services.Cpp.ZoneMarker', $true)
$zoneAttribute = $hostMarker.GetCustomAttributesData() | Where-Object { $_.AttributeType.Name -eq 'ZoneMarkerAttribute' }
if (-not $zoneAttribute -or -not $zoneMarker.IsDefined($zoneAttribute.AttributeType, $false)) {
    throw 'Missing host zone marker attribute.'
}
foreach ($requirement in $hostMarker.GetInterfaces() + $serviceMarker.GetInterfaces()) {
    if (-not $requirement.IsAssignableFrom($zoneMarker)) { throw "Missing C++ service zone: $requirement" }
}

$elementKindsType = $cppPsi.GetType('JetBrains.ReSharper.Psi.Cpp.Language.CppDeclaredElementTypes', $true)
foreach ($case in @(
    @('GLOBAL_OPERATOR', '', 'global_operator'),
    @('MEMBER_OPERATOR', 'Owner', 'member_operator'),
    @('CONVERSION_OPERATOR', 'Owner', 'conversion_operator'),
    @('LITERAL_OPERATOR', '', 'literal_operator'),
    @('CONCEPT', '', 'concept'),
    @('GLOBAL_FUNCTION', '', 'function'),
    @('MEMBER_FUNCTION', 'Owner', 'method'),
    @('CONSTRUCTOR', 'Owner', 'constructor'),
    @('DESTRUCTOR', 'Owner', 'destructor'),
    @('CLASS', '', 'class'),
    @('STRUCT', '', 'struct'),
    @('ENUM', '', 'enum'),
    @('TYPE_ALIAS', '', 'alias'),
    @('TEMPLATE_PARAMETER', '', 'parameter')
)) {
    $kindProxy.ElementType = $elementKindsType.GetField($case[0]).GetValue($null)
    $actualKind = $normalizeKindMethod.Invoke($null, [object[]]@($kindElement, $case[1]))
    if ($actualKind -cne $case[2]) {
        throw "Kind $($case[0]) must normalize to $($case[2]), got $actualKind."
    }
}

# Use inert instances of the locked SDK types. No IDE, solution, PSI or file mutation is involved.
$assetType = $cppServices.GetType('JetBrains.ReSharper.Feature.Services.Cpp.UE4.UEAsset.Search.UnrealAssetOccurence', $true)
$cppOccurrenceType = $cppServices.GetType('JetBrains.ReSharper.Feature.Services.Cpp.Occurrences.CppDeclaredElementOccurrence', $true)
$asset = [Runtime.CompilerServices.RuntimeHelpers]::GetUninitializedObject($assetType)
$unavailableCpp = [Runtime.CompilerServices.RuntimeHelpers]::GetUninitializedObject($cppOccurrenceType)
$occurrencesMethod = $engineType.GetMethod('GetCppOccurrenceElements', $staticFlags)
$occurrenceType = $occurrencesMethod.GetParameters()[0].ParameterType.GetGenericArguments()[0]
$occurrences = [Array]::CreateInstance($occurrenceType, 3)
$occurrences.SetValue($asset, 0)
$occurrences.SetValue($unavailableCpp, 1)
# Entry 2 stays null: an unknown/missing result must not silently become a scope exclusion.
$occurrenceArguments = [object[]]@($occurrences, 0)
$returned = $occurrencesMethod.Invoke($null, $occurrenceArguments)
if ($returned.Length -ne 0 -or $occurrenceArguments[1] -ne 2) {
    throw 'Unavailable C++ and unknown results must be counted; known asset results must be excluded.'
}

$qualifierType = $cppServices.GetType('JetBrains.ReSharper.Feature.Services.Cpp.CodeStructure.CppCodeStructureQualifierElement', $true)
$truncationType = $cppServices.GetType('JetBrains.ReSharper.Feature.Services.Cpp.CodeStructure.CppTooManyElementsCodeStructureElement', $true)
$group = [Runtime.CompilerServices.RuntimeHelpers]::GetUninitializedObject($qualifierType)
$child = [Runtime.CompilerServices.RuntimeHelpers]::GetUninitializedObject($truncationType)
$childrenField = $qualifierType.BaseType.GetField('myChildren', $instanceFlags)
$children = [Activator]::CreateInstance($childrenField.FieldType)
$children.Add($child)
$childrenField.SetValue($group, $children)
$collectMethod = $engineType.GetMethod('CollectFileSymbols', $instanceFlags)
$lifetimeType = $collectMethod.GetParameters()[0].ParameterType
$eternalField = $lifetimeType.GetField('Eternal', [Reflection.BindingFlags]'Public,Static')
$eternal = if ($null -ne $eternalField) { $eternalField.GetValue($null) } else { $lifetimeType.GetProperty('Eternal').GetValue($null) }
$mapped = [Activator]::CreateInstance($collectMethod.GetParameters()[5].ParameterType)
$collectArguments = [object[]]@($eternal, $group, 'unused.cpp', -1, -1, $mapped, 0, 0, $false)
$engine = [Runtime.CompilerServices.RuntimeHelpers]::GetUninitializedObject($engineType)
$null = $collectMethod.Invoke($engine, $collectArguments)
if ($mapped.Count -ne 0 -or $collectArguments[6] -ne 0 -or $collectArguments[7] -ne 0 -or -not $collectArguments[8]) {
    throw 'Qualifier groups must not count as missing declarations, and their children must still be visited.'
}

# A virtual path value is sufficient. No physical file or project is created.
$fileLocationType = $cppPsi.GetType('JetBrains.ReSharper.Psi.Cpp.Caches.CppFileLocation')
$v = $fileLocationType.GetProperty('Location').PropertyType
$contextType = $v.GetMethod("Parse").GetParameters()[1].ParameterType.Assembly.GetType("JetBrains.Util.InteractionContext")
$localContext = $contextType.GetField('Local').GetValue($null)
$strategy = [Enum]::Parse($v.GetMethod("Parse").GetParameters()[2].ParameterType,"DO_NOT_INTERN")
$virt = $v.GetMethod("Parse").Invoke($null,[object[]]@([IO.Path]::GetFullPath('fixture.cpp'),$localContext,$strategy))
$fixtureFile = [Activator]::CreateInstance($fileLocationType,[object[]]@($virt))
$symbolType = $cppPsi.GetType('JetBrains.ReSharper.Psi.Cpp.Symbols.ICppSymbol', $true)
$testSymbol = [Reflection.DispatchProxy]::Create($symbolType, [ConsumerDiagnosticsDeclaredElementProxy])
$fixtureSymbols = [Array]::CreateInstance($symbolType, 1)
$fixtureSymbols.SetValue($testSymbol, 0)
$kindProxy.Symbols = $fixtureSymbols
$mapLocations = $engineType.GetMethod('GetSymbolLocations', $instanceFlags)
$libraryFiles = $fileLocationType.GetField('ALL_LIBRARY_FILES').GetValue($null)
if (-not $libraryFiles.Length) { throw 'Expected embedded C++ library files.' }
foreach ($stub in $libraryFiles) {
    if (-not ($stub.IsStandardLibraryFile() -or $stub.IsUnrealGeneratedStubFile())) {
        throw 'Recheck which SDK library entries may be excluded from physical locations.'
    }
    $testSymbol.FileLocation = $stub.PSObject.BaseObject
    $locations = $mapLocations.Invoke($engine, [object[]]@($kindElement, $eternal))
    if ($locations.MissingPhysicalLocation) { throw 'Embedded source stubs must not count as lost physical locations.' }
}
$testSymbol.FileLocation = $fixtureFile
$failedLocations = $mapLocations.Invoke($engine, [object[]]@($kindElement, $eternal))
if (-not $failedLocations.MissingPhysicalLocation) { throw 'A physical symbol without coordinates must be reported.' }
$testSymbol.MappingFailure = [OperationCanceledException]::new()
try {
    $null = $mapLocations.Invoke($engine, [object[]]@($kindElement, $eternal))
    throw 'Cancellation was swallowed while mapping locations.'
} catch {
    if ($_.Exception.GetBaseException() -isnot [OperationCanceledException]) { throw }
}

# A partial candidate and a healthy one can have exactly the same serialized summary.
$coverageType = $engineType.GetNestedType('LocationCoverage', [Reflection.BindingFlags]::NonPublic)
$coverage = [Activator]::CreateInstance($coverageType, [object[]]@($eternal))
$summaryType = $backend.GetType('Bathur.ReSharperMcpToolset.Protocol.CppSymbolSummary', $true)
$positionType = $backend.GetType('Bathur.ReSharperMcpToolset.Protocol.CppSourcePosition', $true)
$position = [Activator]::CreateInstance($positionType, [object[]]@('fixture.h', 5, 8))
$summaryArgs = [object[]]@('F', 'F', 'function', 'void()', '', '', $position, $true, 1, 0)
$partial = [Activator]::CreateInstance($summaryType, $summaryArgs)
$healthy = [Activator]::CreateInstance($summaryType, $summaryArgs)
$coverage.Observe($partial, $failedLocations.MissingPhysicalLocation)
$coverage.Observe($healthy, $false)
$issues = [Activator]::CreateInstance($coverageType.GetMethod('Report').GetParameters()[0].ParameterType)
$page = [Array]::CreateInstance($summaryType, 1)
$page.SetValue($healthy, 0)
if ($coverage.Report($issues, $page) -or $issues.Count) { throw 'An off-page omission leaked into the response.' }
$page.SetValue($partial, 0)
if (-not $coverage.Report($issues, $page) -or $issues.Count -ne 1 -or
    $issues[0].Code -cne 'incomplete_symbol_locations') { throw 'Missing partial location diagnostic.' }
$issues.Clear()
$summaryArgs[7] = $false
$summaryArgs[8] = 0
$unmapped = [Activator]::CreateInstance($summaryType, $summaryArgs)
$coverage.Observe($unmapped, $false)
$page.SetValue($unmapped, 0)
if (-not $coverage.Report($issues, $page) -or $issues[0].Code -cne 'unmapped_symbol') {
    throw 'An entirely unmapped inspection must still be partial.'
}

# Exercise the production selector through the locked SDK's real virtual-slot walker.
# These already-computed inert relationships do not test parsing or C++ inheritance construction.
$overriddenMethod = $engineType.GetMethod('GetDirectOverriddenEntities', $staticFlags)
$inheritanceType = $overriddenMethod.GetParameters()[1].ParameterType
$classField = $inheritanceType.GetField('Class')
$entityField = $inheritanceType.GetField('Entity')
$slotsField = $inheritanceType.GetField('myVirtualSlots', $instanceFlags)
$hidesField = $inheritanceType.GetField('myHides', $instanceFlags)
$primarySlotType = $cppPsi.GetType('JetBrains.ReSharper.Psi.Cpp.Symbols.CppVTableEntryInfoPrimary', $true)
$inheritanceClass = [Runtime.CompilerServices.RuntimeHelpers]::GetUninitializedObject($classField.FieldType)
# Mark only the in-memory fixture cache ready; never enter SDK project/cache services.
$classField.FieldType.GetField('myIsInheritanceReady', $instanceFlags).SetValue($inheritanceClass, $true)
$completeField = $classField.FieldType.GetField('myIsComplete', $instanceFlags)
$completeField.SetValue($inheritanceClass, $true)
$derivedMethod = [Runtime.CompilerServices.RuntimeHelpers]::GetUninitializedObject($inheritanceType)
$baseMethod = [Runtime.CompilerServices.RuntimeHelpers]::GetUninitializedObject($inheritanceType)
$grandMethod = [Runtime.CompilerServices.RuntimeHelpers]::GetUninitializedObject($inheritanceType)
$hiddenMethod = [Runtime.CompilerServices.RuntimeHelpers]::GetUninitializedObject($inheritanceType)
$classField.SetValue($derivedMethod, $inheritanceClass)
# The existing proxy throws for unexpected calls. The selector must only carry these identities.
$baseEntity = [Reflection.DispatchProxy]::Create($entityField.FieldType, [ConsumerDiagnosticsDeclaredElementProxy])
$grandEntity = [Reflection.DispatchProxy]::Create($entityField.FieldType, [ConsumerDiagnosticsDeclaredElementProxy])
$hiddenEntity = [Reflection.DispatchProxy]::Create($entityField.FieldType, [ConsumerDiagnosticsDeclaredElementProxy])
$entityField.SetValue($baseMethod, $baseEntity)
$entityField.SetValue($grandMethod, $grandEntity)
$entityField.SetValue($hiddenMethod, $hiddenEntity)
$hidesField.SetValue($derivedMethod, [Activator]::CreateInstance($hidesField.FieldType, [object[]]@($hiddenMethod)))

function Assert-DirectOverriddenEntities {
    param([string] $Case, $Model, [object[]] $Expected, [bool] $Complete, [int] $Unavailable)
    $arguments = [object[]]@($eternal, $Model, $false, 0)
    $actual = $overriddenMethod.Invoke($null, $arguments)
    if ($actual.Length -ne $Expected.Length -or $arguments[2] -ne $Complete -or $arguments[3] -ne $Unavailable) {
        throw "Direct override case '$Case' returned incorrect identities or completeness."
    }
    for ($index = 0; $index -lt $Expected.Length; $index++) {
        if (-not [object]::ReferenceEquals($actual[$index], $Expected[$index])) {
            throw "Direct override case '$Case' returned a hidden or non-nearest member."
        }
    }
}

Assert-DirectOverriddenEntities -Case 'missing model' -Model $null -Expected @() -Complete $false -Unavailable 0
Assert-DirectOverriddenEntities -Case 'nonvirtual hides only' -Model $derivedMethod -Expected @() -Complete $true -Unavailable 0
# Establish that this fixture really contains a hide, which the old broader API would return.
if ($derivedMethod.GetBases($true, $true).Count -ne 1) {
    throw 'The hide-only fixture must contain a result in the SDK broader base-member query.'
}

$grandSlot = [Activator]::CreateInstance($primarySlotType, [object[]]@($grandMethod, $grandMethod, $null, $false))
$baseSlot = [Activator]::CreateInstance($primarySlotType, [object[]]@($baseMethod, $baseMethod, $grandSlot, $false))
$derivedSlot = [Activator]::CreateInstance($primarySlotType, [object[]]@($derivedMethod, $derivedMethod, $baseSlot, $false))
$slotsField.SetValue($derivedMethod, [Activator]::CreateInstance($slotsField.FieldType, [object[]]@($derivedSlot)))
Assert-DirectOverriddenEntities -Case 'nearest virtual plus unrelated hide' -Model $derivedMethod -Expected @($baseEntity) -Complete $true -Unavailable 0

$completeField.SetValue($inheritanceClass, $false)
Assert-DirectOverriddenEntities -Case 'incomplete model retains known virtual' -Model $derivedMethod -Expected @($baseEntity) -Complete $false -Unavailable 0
$completeField.SetValue($inheritanceClass, $true)
$entityField.SetValue($baseMethod, $null)
Assert-DirectOverriddenEntities -Case 'unreadable virtual entity' -Model $derivedMethod -Expected @() -Complete $true -Unavailable 1

# Check the same SDK method model after virtual-slot selection. Only the specifier getter is proxied.
$flagsType = $backend.GetType('Bathur.ReSharperMcpToolset.CppMethodFlags', $true)
$readFlags = $flagsType.GetMethod('FromInheritance', $staticFlags)
$specType = $cppPsi.GetType('JetBrains.ReSharper.Psi.Cpp.Symbols.CppPureVirtualSpecifiers', $true)
$entityField.SetValue($derivedMethod, $baseEntity)
$baseEntity.Specifiers = [Enum]::Parse($specType, 'None')
function Assert-MethodFlags {
    param([string] $Case, $Method, [string] $Expected)
    $methodFlags = $readFlags.Invoke($null, [object[]]@(,$Method))
    if ((@($methodFlags.IsVirtual, $methodFlags.IsPureVirtual, $methodFlags.IsFinal) -join '/') -cne $Expected) {
        throw "Incorrect method attributes in case '$Case'."
    }
}

Assert-MethodFlags 'no model' $null 'unknown/unknown/unknown'
Assert-MethodFlags 'implicit virtual override' $derivedMethod 'true/false/false'
$baseEntity.Specifiers = [Enum]::Parse($specType, 'Final')
Assert-MethodFlags 'final override' $derivedMethod 'true/false/true'
$completeField.SetValue($inheritanceClass, $false)
Assert-MethodFlags 'incomplete' $derivedMethod 'unknown/unknown/unknown'
$completeField.SetValue($inheritanceClass, $true)
$slotsField.SetValue($derivedMethod, [Activator]::CreateInstance($slotsField.FieldType))
Assert-MethodFlags 'contradictory final' $derivedMethod 'unknown/unknown/unknown'
$baseEntity.Specifiers = [Enum]::Parse($specType, 'None')
Assert-MethodFlags 'nonvirtual' $derivedMethod 'false/false/false'
$inheritanceType.GetField('IsDeclaredVirtual').SetValue($derivedMethod, $true)
$inheritanceType.GetField('IsPure').SetValue($derivedMethod, $true)
Assert-MethodFlags 'pure virtual' $derivedMethod 'true/true/false'
$inheritanceType.GetField('IsStub').SetValue($derivedMethod, $true)
Assert-MethodFlags 'stub' $derivedMethod 'unknown/unknown/unknown'

$hitType = $backend.GetType('Bathur.ReSharperMcpToolset.CppReferenceHit', $true)
# Use Rider's real qualified-reference pair. Interface membership alone must never exclude this shape.
# Keep it detached, without resolving the node or pretending to exercise a live expression tree.
$ownerType = $cppPsi.GetType('JetBrains.ReSharper.Psi.Cpp.Tree.QualifiedReference', $true)
$owner = [Activator]::CreateInstance($ownerType, $true)
$implementation = $ownerType.GetNestedType('CppQualifiedReferenceReference', [Reflection.BindingFlags]'NonPublic')
$constructor = $implementation.GetConstructors([Reflection.BindingFlags]'Public,NonPublic,Instance')[0]
$customName = [Activator]::CreateInstance($constructor.GetParameters()[1].ParameterType)
$instance = $constructor.Invoke([object[]]@($owner, $customName))
$subordinate = $cppPsi.GetType('JetBrains.ReSharper.Psi.Cpp.Tree.ICppSubordinateReference', $true)
$resolvedOwner = $instance.GetTreeNode()
$selectExpression = $hitType.GetMethod('SelectExpression')
$expression = $selectExpression.Invoke($null, [object[]]@($instance, $resolvedOwner))
if (-not $subordinate.IsInstanceOfType($instance) -or -not [object]::ReferenceEquals($owner, $expression)) {
    throw 'The ordinary C++ qualified reference must reach usage classification.'
}
if ($null -ne $selectExpression.Invoke($null, [object[]]@($null, $resolvedOwner))) {
    throw 'Missing reference must retain an unknown access kind.'
}

$usageName = $hitType.GetMethod('UsageName', $staticFlags)
$usageKind = $usageName.GetParameters()[0].ParameterType
foreach ($pair in @(@('Read', 'read'), @('Write', 'write'), @('ReadWrite', 'read_write'), @('None', 'unknown'))) {
    $actual = $usageName.Invoke($null, [object[]]@([Enum]::Parse($usageKind, $pair[0])))
    if ($actual -cne $pair[1]) { throw "Unexpected usage kind for $($pair[0])." }
}
foreach ($pair in @(
    @('MEMBER_FUNCTION', $false), @('CLASS', $false), @('MACRO_PARAMETER', $false),
    @('TEMPLATE_PARAMETER', $false), @('PARAMETER', $true), @('GLOBAL_VARIABLE', $true),
    @('LOCAL_VARIABLE', $true), @('CLASS_FIELD', $true), @('STRUCT_FIELD', $true), @('UNION_MEMBER', $true)
)) {
    $kindProxy.ElementType = $elementKindsType.GetField($pair[0]).GetValue($null)
    if ($hitType.GetMethod('SupportsUsage').Invoke($null, [object[]]@($kindElement)) -ne $pair[1]) {
        throw "Unexpected usage classification scope for $($pair[0])."
    }
}

# Verify page slicing precedes context materialization. The same long line has two different hits.
$docType = $hitType.GetConstructors()[0].GetParameters()[1].ParameterType
$document = [Reflection.DispatchProxy]::Create($docType, [ConsumerDiagnosticsDeclaredElementProxy])
$document.LineText = '  FirstHit' + ('x' * 790) + 'SecondHit' + ('y' * 500)
$hits = [Array]::CreateInstance($hitType, 3)
$index = 0
foreach ($point in @(@(8, 1), @(5, 801), @(5, 3))) {
    $pos = [Activator]::CreateInstance($positionType, [object[]]@('fixture.h', $point[0], $point[1]))
    $hit = [Activator]::CreateInstance($hitType, [object[]]@($pos, $document, $null))
    $hits.SetValue($hit, $index++)
}
$renderPage = $hitType.GetMethod('RenderPage')
$renderArgs = [object[]]@($hits, $eternal, 1, 1, $false)
$second = $renderPage.Invoke($null, $renderArgs)
if ($document.LineReads -ne 1 -or $second.Length -ne 1 -or $second[0].Location.Column -ne 801 -or
    $second[0].UsageKind -cne 'unknown' -or $renderArgs[4] -or $second[0].Context.Length -gt 500 -or
    -not $second[0].Context.Contains('SecondHit') -or $second[0].Context.Contains('FirstHit')) {
    throw 'Expected exactly one line read and a bounded, hit-centered reference context.'
}
$pastEnd = $renderPage.Invoke($null, [object[]]@($hits, $eternal, [int]::MaxValue, 2, $false))
if ($pastEnd.Length -ne 0 -or $document.LineReads -ne 1) { throw 'Empty page read a document.' }
$contextAt = $hitType.GetMethod('ContextAt', $staticFlags)
$unicodeLine = ('😀' * 510) + 'identifier' + ('🌳' * 510)
$strictUtf8 = [Text.UTF8Encoding]::new($false, $true)
foreach ($column in @(1, 600, 601, 1021, 1600, $unicodeLine.Length)) {
    $fragment = $contextAt.Invoke($null, [object[]]@($unicodeLine, $column))
    $null = $strictUtf8.GetBytes($fragment)
    if ($fragment.Length -gt 500) { throw 'Reference context exceeded the character limit.' }
}
$indented = (' ' * 600) + '  Value  '
if ($contextAt.Invoke($null, [object[]]@($indented, 603)) -cne 'Value') {
    throw 'Whitespace trimming must preserve the original short context.'
}

'PASS: totals, diagnostic order, locations, asset messages, kinds, hierarchy, outline, virtual flags, reference scope and lazy page rendering.'
'These isolated checks do not replace live Rider semantic validation.'
