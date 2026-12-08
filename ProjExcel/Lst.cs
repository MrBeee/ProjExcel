using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

using ExcelDna.Integration;

// Added Bart
using SharpProj;
using SharpProj.Proj;

namespace ProjExcel
{
    public static class Lst
    {
        private static readonly object _authorityListLock = new object();
        private static string[] _authorityListCache;

        private static readonly object _coordinateReferenceSystemListLock = new object();
        private static object[,] _coordinateReferenceSystemListCache;
        private static object[,] _coordinateReferenceSystemListWithoutDeprecatedCache;

        [ExcelFunction(
            Name = "PE.lst.AuthorityList",
            Category = "LST - List related",
            Description = "Provides a (vertical) spillover list with all authorities from the PROJ database")]
        public static object AuthorityList(
            [ExcelArgument("Use header row (true)", Name = "Header")] object header
            )
        {
            try
            {
                bool bHeader = Optional.Check(header, true);
                int nOffset = bHeader ? 1 : 0;
                string[] authorities = GetAuthorityList();
                if (authorities.Length == 0)
                    return "#ERR: No authorities found.";

                object[,] res = new object[authorities.Length + nOffset, 1];

                if (bHeader)
                    res[0, 0] = "Authority";

                for (int i = 0; i < authorities.Length; i++)
                    res[i + nOffset, 0] = authorities[i];

                return res;
            }
            catch (Exception ex)
            {
                return AddIn.ProcessException(ex);
            }
        } // AuthorityList

        internal static string[] GetAuthorityList()
        {
            if (_authorityListCache != null)
                return _authorityListCache;

            lock (_authorityListLock)
            {
                if (_authorityListCache == null)
                    _authorityListCache = BuildAuthorityList();

                return _authorityListCache;
            }
        } // GetAuthorityList

        private static string[] BuildAuthorityList()
        {
            using (ProjContext pjContext = new ProjContext() { EnableNetworkConnections = false })
            {
                return pjContext.GetAuthorities()
                    .Where(authority => !String.IsNullOrWhiteSpace(authority))
                    .Distinct(StringComparer.OrdinalIgnoreCase)
                    .OrderBy(authority => authority, StringComparer.OrdinalIgnoreCase)
                    .ToArray();
            }
        } // BuildAuthorityList

        [ExcelFunction(
            Name = "PE.lst.CoordinateReferenceSystemList",
            Category = "LST - List related",
            Description = "Provides a (vertical) spillover list with all coordinate reference systems from the PROJ database")]
        public static object CoordinateReferenceSystemList(
            [ExcelArgument("Use header row (true)", Name = "Header")] object header,
            [ExcelArgument("Include deprecated CRSs (true)", Name = "AllowDeprecated")] object allowDeprecated = null,
            [ExcelArgument("Filter by authority (blank = all)", Name = "Authority")] object authority = null,
            [ExcelArgument("Filter by celestial body (blank = all)", Name = "CelestialBodyName")] object celestialBodyName = null
            )
        {
            try
            {
                bool bHeader = Optional.Check(header, true);
                bool bAllowDeprecated = Optional.Check(allowDeprecated, true);
                int nOffset = bHeader ? 1 : 0;
                if ((!Optional.IsEmpty(authority) && !(authority is string)) ||
                    (!Optional.IsEmpty(celestialBodyName) && !(celestialBodyName is string)))
                    throw new ArgumentException("Authority and CelestialBodyName must be text values.");

                string authorityFilter = (authority as string)?.Trim();
                string bodyFilter = (celestialBodyName as string)?.Trim();
                object[,] data = string.IsNullOrEmpty(authorityFilter) && string.IsNullOrEmpty(bodyFilter)
                    ? GetCoordinateReferenceSystemList(bAllowDeprecated)
                    : BuildCoordinateReferenceSystemList(bAllowDeprecated, authorityFilter, bodyFilter);
                if (data.GetLength(0) == 0)
                    return "#ERR: No coordinate reference systems found.";

                object[,] res = new object[data.GetLength(0) + nOffset, data.GetLength(1)];

                if (bHeader)
                {
                    res[0, 0] = "Authority";
                    res[0, 1] = "Code";
                    res[0, 2] = "Type";
                    res[0, 3] = "ProjectionName";
                    res[0, 4] = "Name";
                    res[0, 5] = "AreaName";
                    res[0, 6] = "Nr GeoidModels";
                    res[0, 7] = "IsDeprecated";
                }

                for (int i = 0; i < data.GetLength(0); i++)
                {
                    for (int j = 0; j < data.GetLength(1); j++)
                    {
                        res[i + nOffset, j] = data[i, j];
                    }
                }

                return res;
            }
            catch (Exception ex)
            {
                return AddIn.ProcessException(ex);
            }
        } // CoordinateReferenceSystemList

        private static object[,] GetCoordinateReferenceSystemList(bool allowDeprecated)
        {
            object[,] cache = allowDeprecated ? _coordinateReferenceSystemListCache : _coordinateReferenceSystemListWithoutDeprecatedCache;
            if (cache != null)
                return cache;

            lock (_coordinateReferenceSystemListLock)
            {
                if (allowDeprecated)
                {
                    if (_coordinateReferenceSystemListCache == null)
                        _coordinateReferenceSystemListCache = BuildCoordinateReferenceSystemList(true, null, null);

                    return _coordinateReferenceSystemListCache;
                }

                if (_coordinateReferenceSystemListWithoutDeprecatedCache == null)
                    _coordinateReferenceSystemListWithoutDeprecatedCache = BuildCoordinateReferenceSystemList(false, null, null);

                return _coordinateReferenceSystemListWithoutDeprecatedCache;
            }
        } // GetCoordinateReferenceSystemList

        private static object[,] BuildCoordinateReferenceSystemList(bool allowDeprecated, string authority, string celestialBodyName)
        {
            using (ProjContext pjContext = new ProjContext() { EnableNetworkConnections = false })
            {
                if (!string.IsNullOrEmpty(authority))
                {
                    authority = GetAuthorityList().FirstOrDefault(name =>
                        string.Equals(name, authority, StringComparison.OrdinalIgnoreCase));
                    if (authority == null)
                        return new object[0, 8];
                }

                if (!string.IsNullOrEmpty(celestialBodyName))
                {
                    celestialBodyName = pjContext.GetCelestialBodies()
                        .Select(body => body.Name)
                        .FirstOrDefault(name => string.Equals(name, celestialBodyName, StringComparison.OrdinalIgnoreCase));
                    if (celestialBodyName == null)
                        return new object[0, 8];
                }

                var crsItems = pjContext.GetCoordinateReferenceSystems(new CoordinateReferenceSystemFilter
                {
                    AllowDeprecated = allowDeprecated,
                    Authority = authority,
                    CelestialBodyName = celestialBodyName
                }).ToArray();
                object[,] res = new object[crsItems.Length, 8];

                for (int i = 0; i < crsItems.Length; i++)
                {
                    var crsInfo = crsItems[i];

                    res[i, 0] = crsInfo.Authority;
                    res[i, 1] = crsInfo.Code;
                    res[i, 2] = crsInfo.Type.ToString();
                    res[i, 3] = crsInfo.ProjectionName ?? "<undefined>";
                    res[i, 4] = crsInfo.Name;
                    res[i, 5] = crsInfo.AreaName;
                    res[i, 6] = crsInfo.GetGeoidModels().Count;
                    res[i, 7] = crsInfo.IsDeprecated;
                }

                return res;
            }
        } // BuildCoordinateReferenceSystemList

        [ExcelFunction(
            Name = "PE.lst.GeoidModelList",
            Category = "LST - List related",
            Description = "Lists geoid models associated with a database coordinate reference system")]
        public static object GeoidModelList(
            [ExcelArgument(Name = "Header", Description = "Use header row (true)")] object header,
            [ExcelArgument(Name = "Crs", Description = "Single CRS value, for example EPSG:5703")] object crs)
        {
            try
            {
                bool bHeader = Optional.Check(header, true);
                using (ProjContext pjContext = new ProjContext() { EnableNetworkConnections = false })
                using (var coordinateReferenceSystem = Crs.CreateCrs(crs, pjContext))
                {
                    var identifier = coordinateReferenceSystem.Identifiers?.FirstOrDefault();
                    if (identifier == null || string.IsNullOrWhiteSpace(identifier.Authority) || string.IsNullOrWhiteSpace(identifier.Code))
                        throw new ArgumentException("CRS must have a database authority and code to list geoid models.");

                    var crsInfo = pjContext.GetCoordinateReferenceSystems(new CoordinateReferenceSystemFilter
                    {
                        Authority = identifier.Authority,
                        AllowDeprecated = true
                    }).FirstOrDefault(info => string.Equals(info.Code, identifier.Code, StringComparison.OrdinalIgnoreCase));

                    if (crsInfo == null)
                        throw new ArgumentException($"CRS {identifier.Authority}:{identifier.Code} was not found in the PROJ database.");

                    var models = crsInfo.GetGeoidModels();
                    if (models.Count == 0)
                        return "#ERR: No geoid models found for the CRS.";

                    object[,] result = new object[models.Count + (bHeader ? 1 : 0), 2];
                    if (bHeader)
                    {
                        result[0, 0] = "Authority";
                        result[0, 1] = "Name";
                    }

                    for (int i = 0; i < models.Count; i++)
                    {
                        result[i + (bHeader ? 1 : 0), 0] = models[i].Authority;
                        result[i + (bHeader ? 1 : 0), 1] = models[i].Name;
                    }

                    return result;
                }
            }
            catch (Exception ex)
            {
                return AddIn.ProcessException(ex);
            }
        }

        [ExcelFunction(
            Name = "PE.lst.ProjOperationDefinitionList",
            Category = "LST - List related",
            Description = "Lists PROJ operation definitions and their required argument counts")]
        public static object ProjOperationDefinitionList(
            [ExcelArgument("Use header row (true)", Name = "Header")] object header
            )
        {
            try
            {
                bool bHeader = Optional.Check(header, true);
                int nOffset = bHeader ? 1 : 0;
                ProjOperationDefinition.ProjOperationDefinitionCollection v = ProjOperationDefinition.All;
                int nCount = v.Count;
                if (nCount == 0)
                    return "#ERR: No PROJ operation definitions found.";

                object[,] res = new object[nCount + nOffset, 5];
                int i = 0;

                if (bHeader)
                {
                    res[i, 0] = "Name";
                    res[i, 1] = "Type";
                    res[i, 2] = "Title";
                    res[i, 3] = "Details";
                    res[i, 4] = "Nr. Arguments";
                    i++;
                }

                foreach (ProjOperationDefinition m in v)
                {
                    res[i, 0] = m.Name;
                    res[i, 1] = m.Type.ToString();
                    res[i, 2] = m.Title;
                    res[i, 3] = m.Details ?? "<not available>";
                    res[i, 4] = m.RequiredArguments.Count;
                    i++;
                }
                return res;
            }
            catch (Exception ex)
            {
                return AddIn.ProcessException(ex);
            }
        }

        [ExcelFunction(
            Name = "PE.lst.UnitOfMeasurementList",
            Category = "LST - List related",
            Description = "Lists PROJ database units of measurement, optionally filtered by category")]
        public static object UnitOfMeasurementList(
            [ExcelArgument(Name = "Header", Description = "Use header row (true)")] object header,
            [ExcelArgument(Name = "Category", Description = "Unit category (blank = all categories)")] object category = null)
        {
            try
            {
                if (!Optional.IsEmpty(category) && !(category is string))
                    throw new ArgumentException("Category must be a text value.");

                bool bHeader = Optional.Check(header, true);
                string categoryFilter = (category as string)?.Trim();
                using (ProjContext pjContext = new ProjContext() { EnableNetworkConnections = false })
                {
                    var units = pjContext.GetUnitsOfMeasurement(new UnitOfMeasurementFilter())
                        .Where(unit => string.IsNullOrEmpty(categoryFilter) ||
                            string.Equals(unit.Category, categoryFilter, StringComparison.OrdinalIgnoreCase))
                        .ToList();

                    if (units.Count == 0)
                        return "#ERR: No units of measurement found.";

                    object[,] result = new object[units.Count + (bHeader ? 1 : 0), 6];
                    int offset = bHeader ? 1 : 0;
                    if (bHeader)
                    {
                        result[0, 0] = "Category";
                        result[0, 1] = "Name";
                        result[0, 2] = "ShortName";
                        result[0, 3] = "Authority";
                        result[0, 4] = "Code";
                        result[0, 5] = "ConversionFactor";
                    }

                    for (int i = 0; i < units.Count; i++)
                    {
                        var unit = units[i];
                        result[i + offset, 0] = unit.Category;
                        result[i + offset, 1] = unit.Name;
                        result[i + offset, 2] = unit.ShortName;
                        result[i + offset, 3] = unit.Identifier?.Authority;
                        result[i + offset, 4] = unit.Identifier?.Code;
                        result[i + offset, 5] = unit.ConversionFactor;
                    }

                    return result;
                }
            }
            catch (Exception ex)
            {
                return AddIn.ProcessException(ex);
            }
        }

        [ExcelFunction(
            Name = "PE.lst.CelestialBodyList",
            Category = "LST - List related",
            Description = "Provides a (vertical) spillover list with all celestial bodies from the PROJ database")]
        public static object CelestialBodyList(
            [ExcelArgument("Use header row (true)", Name = "Header")] object header
            )
        {
            try
            {
                bool bHeader = Optional.Check(header, true);
                int nOffset = bHeader ? 1 : 0;
                using (ProjContext pjContext = new ProjContext() { EnableNetworkConnections = false })
                {
                    var bodies = pjContext.GetCelestialBodies();
                    int nCount = bodies.Count;
                    if (nCount == 0)
                        return "#ERR: No celestial bodies found.";

                    object[,] res = new object[nCount + nOffset, 3];
                    int i = 0;

                    if (bHeader)
                    {
                        res[i, 0] = "Name";
                        res[i, 1] = "Authority";
                        res[i, 2] = "IsEarth";
                        i++;
                    }

                    foreach (var p in bodies)
                    {
                        res[i, 0] = p.Name;
                        res[i, 1] = p.Authority;
                        res[i, 2] = p.IsEarth;
                        i++;
                    }
                    return res;
                }
            }
            catch (Exception ex)
            {
                return AddIn.ProcessException(ex);
            }
        } // CelestialBodyList
    }
}
