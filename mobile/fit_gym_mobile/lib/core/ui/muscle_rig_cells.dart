// Generated from human-muscle-rig 1.0.0 (human-muscle-rig.json, CC BY 4.0): palette cells of the
// lighter model for each muscle key of guides.json, by side (0 = left, 1 = right). Cells include the
// muscle's patches and, for the erector spinae, the fascia it lies under (`surface`).
const rigMuscleCells = <String, List<List<int>>>{
  'adductorMagnus': [
    [271],
    [270],
  ],
  'bicepsBrachii': [
    [195, 197],
    [194, 196],
  ],
  'brachialis': [
    [201],
    [200],
  ],
  'deltoid': [
    [181, 183, 185],
    [180, 182, 184],
  ],
  'erectorSpinae': [
    [159, 373, 375, 377, 381, 383, 386, 403],
    [158, 372, 374, 376, 380, 382, 385, 402],
  ],
  'gastrocnemius': [
    [285, 287],
    [284, 286],
  ],
  'gluteusMaximus': [
    [241, 349, 351],
    [240, 348, 350],
  ],
  'gluteusMedius': [
    [243, 347],
    [242, 346],
  ],
  'hamstrings': [
    [277, 279, 281, 283],
    [276, 278, 280, 282],
  ],
  'latissimusDorsi': [
    [139, 373],
    [138, 372],
  ],
  'obliques': [
    [131, 133, 335, 369, 379],
    [130, 132, 334, 368, 378],
  ],
  'pectoralisMajor': [
    [143, 145, 147, 365, 367],
    [142, 144, 146, 364, 366],
  ],
  'quadriceps': [
    [259, 261, 263, 341, 343, 345],
    [258, 260, 262, 340, 342, 344],
  ],
  'rectusAbdominis': [
    [129],
    [128],
  ],
  'rhomboidMajor': [
    [155, 357, 381],
    [154, 356, 380],
  ],
  'soleus': [
    [289],
    [288],
  ],
  'transversusAbdominis': [
    [369, 379],
    [368, 378],
  ],
  'trapezius': [
    [151, 153, 179, 357, 361, 363, 371, 375, 377, 381, 383],
    [150, 152, 178, 356, 360, 362, 370, 374, 376, 380, 382],
  ],
  'tricepsBrachii': [
    [203, 205, 207],
    [202, 204, 206],
  ],
};

const rigPaletteCells = 512, rigPaletteCellPixels = 4, rigPaletteRows = 8;
const rigPaletteShadeMin = 0.42;

/// Default colour of each layer's cell range in the full model: (first cell, last cell, r, g, b).
const rigLayerColors = [
  (128, 383, 150, 152, 158),
  (0, 127, 232, 226, 205),
  (384, 479, 214, 219, 228),
  (480, 495, 150, 152, 158),
];
