# ProjExcel Add-in

### An Excel extension library (*.xll) for Coordinate Transformation functions

#### 1	Introduction

`ProjExcel` is an Excel-DNA add-in that exposes a number of user-defined functions (UDFs) for *Coordinate Transformation* as an Excel extension. The code is based on a number of open source libraries, that are available for download on [GitHub](https://github.com/).  

ProjExcel is made available under the [ZLib license](License.md).   It depends on the following libraries ([nuget](https://www.nuget.org/) packages):

| Library                                                      | Assembly type  | Version         | License type |
| ------------------------------------------------------------ | -------------- | --------------- | :----------: |
| [SharpProj](https://github.com/AmpScm/SharpProj)             | Mixed / Native | 9.5001.295.0    |  Apache 2.0  |
| [ExcelDna](https://github.com/Excel-DNA/ExcelDna).Integration | Managed .NET   | 1.10.0-preview5 |     ZLIB     |
| [ExcelDna](https://github.com/Excel-DNA/ExcelDna).IntelliSense | Managed .NET   | 1.10.0-preview5 |     ZLIB     |
| [MathNet](https://numerics.mathdotnet.com/).Numeric          | Managed .NET   | 6.0.0.0         |     MIT      |

The three managed .NET libraries have been packed in the Excel extension itself (called `ProjExcel-AddIn-packed.xll` and  `ProjExcel-AddIn64-packed.xll` for the 64-bit version).  SharpProj is a mixed mode (C++/CLI) assembly, that requires access to the native proj code (`proj.db` and `proj.ini`). So for the Add-in to function, the end user needs to have access to:

- ProjExcel-AddIn64-packed.dll (*for 64 bit Excel*), or ProjExcel-AddIn-packed.dll (*for 32 bit Excel*)
- SharpProj.dll
- proj.db
- proj.ini

Note that **SharpProj** is the **core package** for the Add-in as it makes the [proj library](https://proj.org/index.html) (*written in C/C++*) accessible from managed code (C#). This translation from native code to managed code is essential, as the Excel DNA library (*that creates the UDFs*) has been written in C#. 

> [!NOTE]
>
> **[PROJ](https://proj.org/en/stable/index.html)** is a generic coordinate transformation software that transforms geospatial coordinates from one coordinate reference system (CRS) to another. This includes cartographic projections as well as geodetic transformations. PROJ is released under the [X/MIT open source license](https://proj.org/en/stable/about.html#license).
>
> PROJ started purely as a cartography application letting users convert geodetic coordinates into projected coordinates using a number of different cartographic projections. Over the years, as the need has become apparent, support for datum shifts has worked its way into PROJ as well. Today PROJ supports more than a hundred different map projections and can transform coordinates between datums using all but the most obscure geodetic techniques. 
>
> PROJ is widely used in the industry, for instance [QGIS](https://www.qgis.org/en/site/), depends on it. QGIS is a very well established Open Source Geographic Information System in the geospatial industry. 

> [!NOTE]
>
> [**SharpProj**](https://github.com/ampscm/SharpProj) v9.5001.295.0 makes use of proj v9.5.1 released on 1st Dec 2024.   As of 4 October 2026, the latest version of proj is v9.8.1. Instructions to update SharpProj to a later version of proj can be found [here](https://github.com/ampscm/SharpProj).



#### 2	Excel UDFs

> The UDFs are categorized using a naming convention consisting of three characters. There are seven such categories: 
>
> 1. **crs** for coordinate reference system functions,  
> 2. **deg** for angle conversion functions, 
> 3. **gps** for gpx and kml functions
> 4. **lib** for library functions
> 5. **lst** for list functions
> 6. **trf** for coordinate transform functions
> 7. **tst** for some test functions
>
> The full API is provided in `API_ProjExcel.xlsx`, available in the docs folder



#### 3	Installation

As already mentioned; the packed XLL is not a standalone file: copy the matching `SharpProj.dll`, `proj.db`, and `proj.ini` from the same `ProjExcel/bin/x64/Release` or `ProjExcel/bin/x86/Release` directory alongside it. Use the x64 output for 64-bit Excel and the x86 output for 32-bit Excel; do not mix the two `SharpProj.dll` versions. `MathNet.Numerics.dll` and the add-in's managed code are included in the packed XLL.

To install the `ProjExcel` add-in, follow these steps:

1. Download the latest release from [GitHub](https://github.com/MrBeee/ProjExcel/tree/main).
2. Extract the contents of the bin\x64\Release directory or the bin\x86\Release directory to a folder of your choice.
3. Open Excel and navigate to `File` > `Options` > `Add-ins`.
4. At the bottom of the window, select `Excel Add-ins` from the `Manage` dropdown and click `Go...`.
5. Click `Browse...` and locate the `SeismicExcel.xll` file you extracted earlier.
6. Select the file and click `OK` to add it to your Excel environment.
7. Use of the various UDF's is demonstrated in the workbooks in the [ExcelTests](https://github.com/MrBeee/ProjExcel/tree/main/ExcelTests) folder 
8. Alternatively, you can double-click the *.xll, which will launch Excel, with the question whether to load the xll file.



#### 4	Usage

Once installed, you can start using the functions directly in your Excel worksheets. Simply type the function name in a cell, followed by any required arguments. For example:

`=PE.lst.AuthorityList()` will return a list of the available CRS authorities available in the  add-in.

`=PE.trf.Apply(4326, 28992, 12.0, 55.0)` will transform the `WGS84` (long, lat) values into `Amersfoort / RD New`   Easting and Northing 
(577957.9509	799326.6764)



#### 5	Contributing

We welcome contributions to the `SeismicExcel` project! If you would like to contribute, please follow these steps:

1. Fork the repository.
2. Create a new branch for your feature or bug fix.
3. Make your changes and commit them with clear messages.
4. Push your changes to your forked repository.
5. Submit a pull request detailing your changes.



#### 6	License

This project is licensed under the MIT License. See the [LICENSE](LICENSE.md) file for more details.



#### 7	Contact

For any inquiries or support, please reach out to the project maintainer at [Bart.Duijndam@ziggo.nl](mailto:Bart.Duijndam@ziggo.nl).