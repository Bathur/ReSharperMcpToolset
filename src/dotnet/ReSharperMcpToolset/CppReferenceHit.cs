// Copyright (C) 2026 Bathur.
// Licensed under GPL-3.0-only with the Rider/ReSharper host linking permission.
// See LICENSE and LICENSING.md in the public source root.

using System;
using System.Collections.Generic;
using System.Linq;
using Bathur.ReSharperMcpToolset.Protocol;
using JetBrains.DocumentModel;
using JetBrains.Lifetimes;
using JetBrains.ReSharper.Psi.Cpp.Language;
using JetBrains.ReSharper.Psi.Cpp.Tree;
using JetBrains.ReSharper.Psi.Cpp.Tree.Util;
using JetBrains.ReSharper.Psi.Cpp.Util;
using JetBrains.ReSharper.Psi.Resolve;
using JetBrains.ReSharper.Psi.Tree;
using TypedDocLine = JetBrains.Util.dataStructures.TypedIntrinsics.Int32<JetBrains.DocumentModel.DocLine>;

namespace Bathur.ReSharperMcpToolset
{
    // Exists only within the mapping read lock. No PSI object crosses a page or request boundary.
    internal sealed class CppReferenceHit
    {
        private const int ContextLimit = 500;
        private readonly IDocument _document;
        private QualifiedReference _expression;

        public CppReferenceHit(CppSourcePosition location, IDocument document, QualifiedReference expression)
        {
            Location = location;
            _document = document;
            _expression = expression;
        }

        public CppSourcePosition Location { get; }

        public static bool SupportsUsage(ICppDeclaredElement target)
        {
            var type = target.GetElementType();
            return type == CppDeclaredElementTypes.CLASS_FIELD ||
                   type == CppDeclaredElementTypes.STRUCT_FIELD ||
                   type == CppDeclaredElementTypes.UNION_MEMBER ||
                   type == CppDeclaredElementTypes.LOCAL_VARIABLE ||
                   type == CppDeclaredElementTypes.GLOBAL_VARIABLE ||
                   type == CppDeclaredElementTypes.PARAMETER;
        }

        public static QualifiedReference SelectExpression(IReference reference, ITreeNode node)
        {
            // Ordinary QualifiedReference references also implement ICppSubordinateReference.
            // The actual predicate may resolve an overload, so defer it until page rendering.
            return reference is ICppReference ? node as QualifiedReference : null;
        }

        public void MergeOccurrence(QualifiedReference expression)
        {
            // Different expansion or translation-unit contexts can share a physical position.
            if (!ReferenceEquals(_expression, expression)) _expression = null;
        }

        public static CppReferenceResult[] RenderPage(
            IEnumerable<CppReferenceHit> hits, Lifetime lifetime, int offset, int limit, out bool incompleteUsage)
        {
            lifetime.ThrowIfNotAlive();
            var page = hits
                .OrderBy(hit => hit.Location.FilePath, StringComparer.OrdinalIgnoreCase)
                .ThenBy(hit => hit.Location.Line)
                .ThenBy(hit => hit.Location.Column)
                .Skip(offset)
                .Take(limit)
                .ToArray();
            var results = new CppReferenceResult[page.Length];
            incompleteUsage = false;
            for (var i = 0; i < page.Length; i++)
            {
                lifetime.ThrowIfNotAlive();
                results[i] = page[i].Render(out var unavailable);
                incompleteUsage |= unavailable;
            }
            lifetime.ThrowIfNotAlive();
            return results;
        }

        private CppReferenceResult Render(out bool usageUnavailable)
        {
            usageUnavailable = false;
            var context = ContextAt(_document.GetLineText((TypedDocLine)(Location.Line - 1)), Location.Column);
            var usage = "unknown";
            if (_expression != null)
            {
                try
                {
                    var id = _expression.Identifier;
                    if (id != null && !CppMacroUtil.CameFromMacroSubstitution(id) &&
                        !_expression.IsSubordinateReference())
                        usage = UsageName(CppTreeUtil.GetUsageKind(_expression));
                }
                catch (Exception ex) when (!(ex is OperationCanceledException))
                {
                    usageUnavailable = true;
                }
            }
            return new CppReferenceResult(Location, context, usage);
        }

        private static string UsageName(CppUsageKind kind)
        {
            switch (kind)
            {
                case CppUsageKind.Read: return "read";
                case CppUsageKind.Write: return "write";
                case CppUsageKind.ReadWrite: return "read_write";
                default: return "unknown";
            }
        }

        private static string ContextAt(string line, int column)
        {
            if (line.Length <= ContextLimit) return line.Trim();
            var left = 0;
            var right = line.Length;
            while (left < right && char.IsWhiteSpace(line[left])) left++;
            while (right > left && char.IsWhiteSpace(line[right - 1])) right--;
            if (right - left <= ContextLimit) return line.Substring(left, right - left);

            // Column is 1-based in the untrimmed document. Reserve space for both ellipses.
            const int width = ContextLimit - 2;
            var start = Math.Max(left, Math.Min(column - 1 - width / 2, right - width));
            var end = start + width;
            if (char.IsLowSurrogate(line[start]) && start > left) start++;
            if (end < right && char.IsHighSurrogate(line[end - 1])) end--;
            return (start > left ? "…" : "") + line.Substring(start, end - start) + (end < right ? "…" : "");
        }
    }
}
