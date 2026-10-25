using System;
using System.Collections.Generic;
using System.Globalization;
using System.Text;

namespace Nexo.Core
{
    /// <summary>Small JSON reader/writer for the shared catalogs and saves (objects, arrays, numbers, strings, booleans, null).
    /// Unity's JsonUtility cannot read keyed dictionaries such as the Worldscale kits.</summary>
    public static class NexoJson
    {
        public static object Parse(string text)
        {
            int index = 0;
            object value = ReadValue(text, ref index);
            SkipSpace(text, ref index);
            if (index != text.Length) throw new FormatException("Unexpected JSON content at " + index);
            return value;
        }

        static void SkipSpace(string s, ref int i) { while (i < s.Length && char.IsWhiteSpace(s[i])) i++; }

        static object ReadValue(string s, ref int i)
        {
            SkipSpace(s, ref i);
            if (i >= s.Length) throw new FormatException("Unexpected end of JSON");
            char c = s[i];
            if (c == '{') return ReadObject(s, ref i);
            if (c == '[') return ReadArray(s, ref i);
            if (c == '"') return ReadString(s, ref i);
            if (Match(s, ref i, "true")) return true;
            if (Match(s, ref i, "false")) return false;
            if (Match(s, ref i, "null")) return null;
            int start = i;
            while (i < s.Length && "+-0123456789.eE".IndexOf(s[i]) >= 0) i++;
            if (start == i) throw new FormatException("Invalid JSON value at " + start);
            return double.Parse(s.Substring(start, i - start), NumberStyles.Float, CultureInfo.InvariantCulture);
        }

        static bool Match(string s, ref int i, string word)
        {
            if (string.CompareOrdinal(s, i, word, 0, word.Length) != 0) return false;
            i += word.Length;
            return true;
        }

        static Dictionary<string, object> ReadObject(string s, ref int i)
        {
            var result = new Dictionary<string, object>();
            i++;
            SkipSpace(s, ref i);
            if (i < s.Length && s[i] == '}') { i++; return result; }
            while (true)
            {
                SkipSpace(s, ref i);
                string key = ReadString(s, ref i);
                SkipSpace(s, ref i);
                if (i >= s.Length || s[i] != ':') throw new FormatException("Expected ':' at " + i);
                i++;
                result[key] = ReadValue(s, ref i);
                SkipSpace(s, ref i);
                if (i < s.Length && s[i] == ',') { i++; continue; }
                if (i < s.Length && s[i] == '}') { i++; return result; }
                throw new FormatException("Expected ',' or '}' at " + i);
            }
        }

        static List<object> ReadArray(string s, ref int i)
        {
            var result = new List<object>();
            i++;
            SkipSpace(s, ref i);
            if (i < s.Length && s[i] == ']') { i++; return result; }
            while (true)
            {
                result.Add(ReadValue(s, ref i));
                SkipSpace(s, ref i);
                if (i < s.Length && s[i] == ',') { i++; continue; }
                if (i < s.Length && s[i] == ']') { i++; return result; }
                throw new FormatException("Expected ',' or ']' at " + i);
            }
        }

        static string ReadString(string s, ref int i)
        {
            if (i >= s.Length || s[i] != '"') throw new FormatException("Expected string at " + i);
            i++;
            var builder = new StringBuilder();
            while (i < s.Length)
            {
                char c = s[i++];
                if (c == '"') return builder.ToString();
                if (c != '\\') { builder.Append(c); continue; }
                char e = s[i++];
                switch (e)
                {
                    case 'n': builder.Append('\n'); break;
                    case 't': builder.Append('\t'); break;
                    case 'r': builder.Append('\r'); break;
                    case 'b': builder.Append('\b'); break;
                    case 'f': builder.Append('\f'); break;
                    case 'u': builder.Append((char)Convert.ToInt32(s.Substring(i, 4), 16)); i += 4; break;
                    default: builder.Append(e); break;
                }
            }
            throw new FormatException("Unterminated string");
        }

        public static string Write(object value)
        {
            var builder = new StringBuilder();
            WriteValue(builder, value);
            return builder.ToString();
        }

        static void WriteValue(StringBuilder b, object value)
        {
            switch (value)
            {
                case null: b.Append("null"); break;
                case bool flag: b.Append(flag ? "true" : "false"); break;
                case string text: WriteString(b, text); break;
                case int number: b.Append(number.ToString(CultureInfo.InvariantCulture)); break;
                case long number: b.Append(number.ToString(CultureInfo.InvariantCulture)); break;
                case float number: b.Append(((double)number).ToString("R", CultureInfo.InvariantCulture)); break;
                case double number: b.Append(number.ToString("R", CultureInfo.InvariantCulture)); break;
                case IDictionary<string, object> map:
                    b.Append('{');
                    bool first = true;
                    foreach (var pair in map)
                    {
                        if (!first) b.Append(',');
                        first = false;
                        WriteString(b, pair.Key);
                        b.Append(':');
                        WriteValue(b, pair.Value);
                    }
                    b.Append('}');
                    break;
                case System.Collections.IEnumerable list:
                    b.Append('[');
                    bool head = true;
                    foreach (object item in list)
                    {
                        if (!head) b.Append(',');
                        head = false;
                        WriteValue(b, item);
                    }
                    b.Append(']');
                    break;
                default: throw new ArgumentException("Unsupported JSON value " + value.GetType());
            }
        }

        static void WriteString(StringBuilder b, string text)
        {
            b.Append('"');
            foreach (char c in text)
            {
                if (c == '"' || c == '\\') b.Append('\\').Append(c);
                else if (c == '\n') b.Append("\\n");
                else if (c < ' ') b.Append("\\u").Append(((int)c).ToString("x4"));
                else b.Append(c);
            }
            b.Append('"');
        }

        // Typed accessors keep catalog parsing short and tolerant of missing optional fields.
        public static Dictionary<string, object> Obj(object value) => value as Dictionary<string, object> ?? new Dictionary<string, object>();
        public static List<object> Arr(object value) => value as List<object> ?? new List<object>();
        public static Dictionary<string, object> Obj(this Dictionary<string, object> map, string key) => map.TryGetValue(key, out object v) ? Obj(v) : new Dictionary<string, object>();
        public static List<object> Arr(this Dictionary<string, object> map, string key) => map.TryGetValue(key, out object v) ? Arr(v) : new List<object>();
        public static double Num(this Dictionary<string, object> map, string key, double fallback = 0) => map.TryGetValue(key, out object v) && v is double d ? d : fallback;
        public static string Str(this Dictionary<string, object> map, string key, string fallback = "") => map.TryGetValue(key, out object v) && v is string s ? s : fallback;
        public static bool Bool(this Dictionary<string, object> map, string key, bool fallback = false) => map.TryGetValue(key, out object v) && v is bool b ? b : fallback;
    }
}
