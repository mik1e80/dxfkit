using System;
using System.IO;
using Teigha.DatabaseServices;
using Teigha.Geometry;
using Teigha.Runtime;

public sealed class SpaceFixture
{
    [CommandMethod("DXFKITSPACEFIXTURE")]
    public static void Export()
    {
        string target = Environment.GetEnvironmentVariable("DXFKIT_SPACE_EXPORT_DIR");
        if (String.IsNullOrEmpty(target))
            target = Path.GetDirectoryName(typeof(SpaceFixture).Assembly.Location);

        string log = Path.Combine(target, "export.log");
        try
        {
            using (var db = new Database(true, true))
            {
                using (var tx = db.TransactionManager.StartTransaction())
                {
                    var layers = (LayerTable)tx.GetObject(db.LayerTableId, OpenMode.ForWrite);
                    var layer = new LayerTableRecord { Name = "CUT" };
                    ObjectId cut = layers.Add(layer);
                    tx.AddNewlyCreatedDBObject(layer, true);

                    var model = (BlockTableRecord)tx.GetObject(
                        SymbolUtilityServices.GetBlockModelSpaceId(db), OpenMode.ForWrite);
                    var paper = (BlockTableRecord)tx.GetObject(
                        SymbolUtilityServices.GetBlockPaperSpaceId(db), OpenMode.ForWrite);

                    AddLine(tx, model, cut, 0, 0, 100, 0);
                    AddLine(tx, model, cut, 100, 0, 100, 60);
                    AddLine(tx, model, cut, 100, 60, 0, 60);
                    AddLine(tx, paper, cut, 0, 60, 0, 0);
                    tx.Commit();
                }
                db.DxfOut(Path.Combine(target, "03-bricscad-v20-r12-mixed-spaces.dxf"), 16, DwgVersion.AC1009);
            }
            File.WriteAllText(log, "EXPORTED AC1009\n");
        }
        catch (System.Exception error)
        {
            File.WriteAllText(log, error.ToString());
        }
    }

    private static void AddLine(Transaction tx, BlockTableRecord space, ObjectId layer,
                                double x, double y, double u, double v)
    {
        var line = new Line(new Point3d(x, y, 0), new Point3d(u, v, 0));
        space.AppendEntity(line);
        tx.AddNewlyCreatedDBObject(line, true);
        line.LayerId = layer;
    }
}
