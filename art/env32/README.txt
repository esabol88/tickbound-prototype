SCYLD | Environment collection
Use Sheets for atlas imports or Tiles for individual PNGs. Every cell is 32 x 32 pixels with zero margins or spacing. Index.csv maps each occupied slot to its individual file. Identical sprites share one file. Coordinates and IDs start at zero. Blank slots preserve original positions in Keep, Furnishings and World.

Use Flagstones for the Keep floor. For Walls add 1 for a wall north, 2 east, 4 south and 8 west. The sum is the column. Choose any of eight rows. The tile ID is 16 times the row plus the column. Keep.csv and Hall.csv contain wall IDs with -1 for empty cells.

Draw Weathering and Wear as optional overlays. Examples/placements.json uses [Weathering ID, column, row] in drawing order. Light.png belongs to this specific example. The preview includes characters for scale only.

Keep and Furnishings contain props, fixtures and modular interior elements. Furniture.csv labels the front-facing pieces in Furnishings. World covers outdoor terrain, trees, snow, caves and props. Pass contains strategic map scenery. CryptAndCastle groups earlier environmental pieces. Suffixes such as _1_0 identify the column and row within a multi-cell object.
