// Copyright (C) 2026 Bathur.
// Licensed under GPL-3.0-only with the Rider/ReSharper host linking permission.
// See LICENSE and LICENSING.md in the public source root.

using JetBrains.ReSharper.Feature.Services.Cpp.DeclaredElements;
using JetBrains.ReSharper.Psi.Cpp.Language;
using JetBrains.ReSharper.Psi.Cpp.Resolve;
using JetBrains.ReSharper.Psi.Cpp.Symbols;

namespace Bathur.ReSharperMcpToolset
{
    internal sealed class CppMethodFlags
    {
        public static readonly CppMethodFlags Unknown = new CppMethodFlags("unknown", "unknown", "unknown");

        private CppMethodFlags(string isVirtual, string isPureVirtual, string isFinal)
        {
            IsVirtual = isVirtual;
            IsPureVirtual = isPureVirtual;
            IsFinal = isFinal;
        }

        public string IsVirtual { get; }
        public string IsPureVirtual { get; }
        public string IsFinal { get; }

        public static CppMethodFlags Read(ICppDeclaredElement element)
        {
            var type = element.GetElementType();
            if (type != CppDeclaredElementTypes.MEMBER_FUNCTION &&
                type != CppDeclaredElementTypes.MEMBER_OPERATOR &&
                type != CppDeclaredElementTypes.CONVERSION_OPERATOR &&
                type != CppDeclaredElementTypes.DESTRUCTOR)
                return Unknown;

            // The original resolved element carries the declarator. A canonical linkage
            // wrapper used to present global source positions need not have one.
            var declarator = CppDeclaredElementUtil.GetResolveEntityFromDeclaredElement(element)
                as ICppDeclaratorResolveEntity;
            var grouped = CppResolveEntityUtil.FindGroupedDeclarator(declarator)
                as ICppGroupedFunctionDeclaratorResolveEntity;
            return grouped == null ? Unknown : FromInheritance(CppMethodInheritanceInfo.GetCached(grouped));
        }

        private static CppMethodFlags FromInheritance(CppMethodInheritanceInfo method)
        {
            if (method == null || method.IsStub || method.IsImplicit || method.Entity == null || !method.IsComplete)
                return Unknown;

            // Inherited virtual methods can omit the virtual keyword. The grouped entity
            // supplies specifiers from the declaration even at an out-of-line definition.
            var isVirtual = method.IsVirtual || method.IsDeclaredVirtual;
            var isFinal = CppInheritanceUtil.IsFinal(method.Entity);
            if (!isVirtual && (method.IsPure || isFinal)) return Unknown;
            return new CppMethodFlags(
                isVirtual ? "true" : "false",
                method.IsPure ? "true" : "false",
                isFinal ? "true" : "false");
        }
    }
}
