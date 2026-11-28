/**
 * WRITTEN FIGURE — a figure, a text that cannot be read, cotton threads
 * ------------------------------------------------------------------
 * Processing 4 (Java mode).
 *
 * Layers, bottom to top:
 *  1. Paper.
 *  2. A grid of abstract letter forms, 6 x 10, spread evenly over the
 *     whole canvas, one form to a cell. Every form is made of two real
 *     letters of Inter Black, each cut to a band of its height and
 *     mirrored, turned over or laid on its side, then fused into one
 *     shape and scaled to fill its cell, so the page looks as if it is
 *     trying to say something and never does.
 *  3. The human figure from data/background.jpg, in black line only.
 *  4. Long organic cotton threads in warm colours, contrasting with the
 *     cool forms. One thread runs along every row and one down every
 *     column: it wraps each form it reaches all the way round, often
 *     more than once, cutting across it between turns, then travels on
 *     to the next, so every form is
 *     tied to its neighbours horizontally and vertically.
 *  5. Threads in many bright colours that trace the whole contour of
 *     the figure: every outline of its black line is followed end to
 *     end, most of them twice.
 *
 * Format: 1080 x 1920 (9:16), 30 fps — Instagram Reel.
 *
 * Outputs (written next to this sketch):
 *   output/written_figure_1080x1920.png    still of the finished state
 *   frames/reel-####.png                   one PNG per frame
 *   output/written_figure_reel.mp4         via ffmpeg if on PATH
 *
 * No ffmpeg? Use Tools > Movie Maker on the frames folder (30 fps).
 * Font in data/: Inter (SIL Open Font License), licence text alongside.
 */

// ---------- output settings ----------
final int     OUT_W = 1080, OUT_H = 1920;
final int     STILL_SCALE  = 1;     // 1 = 1080 x 1920
final int     FPS          = 30;
final int     INTRO_FRAMES = 45;    // the page and the figure alone
final int     GROW_FRAMES  = 900;   // 30 s of growth
final int     HOLD_FRAMES  = 90;
final boolean RECORD       = true;
final int     SEED         = 2026;

final int PAPER = 0xFFF3EFE6;

// ---------- THE GRID ----------
final int   COLS = 6, ROWS = 10;               // 180 x 192 px cells: the grid fills the canvas
final float FILL = 0.74;                       // a form fills this share of its cell
final float JITTER = 0.05;                     // how far a form may sit off its cell's centre (x cell)
final float TILT = 0.07;                       // and how far it may lean (radians)
final String LETTERS = "ABCDEFGHJKMNPQRSUVWXYZabdefghkmnpqrsuy";
final float BAND_MIN = 0.38, BAND_MAX = 0.6;   // share of a letter's height that is kept
final float JOIN = 0.35;                        // how far the second piece overlaps the first (x its size)
final float MIRROR = 0.5, TURN = 0.4;          // chance a letter is mirrored / turned over
final float SIDEWAYS = 0.32;                   // chance a letter is laid on its side
final float[] INK_ALPHAS = { 0.82, 0.92, 1.0 };
final String[] FORM_COLORS   = { "#1d3bff", "#00a6d6", "#6a2cf0", "#00a36c", "#0f8f8f", "#3b2fb8" };   // cool
final String[] THREAD_COLORS = { "#ff7a00", "#ffc400", "#ff1f8f", "#ff3b1d", "#ff9e2c", "#ff4fb8" };   // warm
final String[] FIGURE_COLORS = { "#ff1f8f", "#ff7a00", "#ffc400", "#00c2e0", "#22c55e", "#6a2cf0", "#ff3b1d", "#1d3bff" };

// ---------- THE FIGURE (pixels of the 1080 x 1920 drawing) ----------
final float   DARK_MAX  = 110;                         // brightest a pixel may be and still count as black line
final float   INK_LIGHT = 185, INK_FULL = 60;          // drawn black from INK_FULL, fading out by INK_LIGHT
final float[] SIGNATURE = { 680, 1815, 780, 1870 };    // a black mark wholly inside this box is drawn but not traced
final float   FIG_MIN_LENGTH = 160;                    // px; shorter outlines are not traced
final float   SECOND_PASS = 1.0;                       // chance an outline is traced a second time

// ---------- THREADS ----------
final float CONTOUR_SPACING = 3;
final float LETTER_MIN_LENGTH = 40;
final int   PER_ROW = 1, PER_COL = 1;          // long threads along each row / down each column
final float WRAP_MIN = 1.3, WRAP_MAX = 2.3;    // turns round each form it reaches
final float SPREAD = 9;                        // how much wider each turn is than the last (px)
final float OFFSET_MIN = 1, OFFSET_MAX = 7;    // distance kept from an outline (px)
final float WOBBLE = 6;
final float LIFT = 14;
final float TRAVEL_TURN = 0.2;                 // how sharply a thread steers towards the next form
final int   PEEL_MIN = 12, PEEL_MAX = 60;
final float STEP_LEN = 2.2, FLOW_SCALE = 0.006, FLOW_TURN = 0.2, CURL = 0.24;
final int   SMOOTH = 3;
final float TW_MIN = 2.4, TW_MAX = 3.6;        // grid threads
final float FIG_TW_MIN = 2.4, FIG_TW_MAX = 3.6;// figure threads
final int   CHUNK = 12, OVERLAP = 10;

PImage bg, figureImg;
boolean[] dark, figInk;
java.awt.Font font;
ArrayList<Form> forms = new ArrayList<Form>();
ArrayList<Ring> rings = new ArrayList<Ring>();
ArrayList<FigRing> figureRings = new ArrayList<FigRing>();
ArrayList<Strand> strands = new ArrayList<Strand>();
PGraphics base, threadLayer;

public void settings() {
  size(OUT_W, OUT_H);
  pixelDensity(1);
}

public void setup() {
  frameRate(FPS);
  bg = loadImage("background.jpg");
  if (bg.width != OUT_W || bg.height != OUT_H) bg.resize(OUT_W, OUT_H);
  makeFigureImage();
  studyBackground();
  traceFigure();
  try {
    font = java.awt.Font.createFont(java.awt.Font.TRUETYPE_FONT, new java.io.File(dataPath("Inter-Black.otf")));
  }
  catch (Exception e) {
    println("could not load Inter-Black.otf, using SansSerif bold");
    font = new java.awt.Font("SansSerif", java.awt.Font.BOLD, 1);
  }
  font = font.deriveFont(1000f);
  buildGrid();
  traceForms();
  buildStrands();

  base = createGraphics(OUT_W, OUT_H);
  base.beginDraw();
  drawBase(base);
  base.endDraw();

  threadLayer = createGraphics(OUT_W, OUT_H);
  threadLayer.beginDraw();
  threadLayer.clear();
  threadLayer.endDraw();
}

public void draw() {
  int f = frameCount - 1;
  float tt = f - INTRO_FRAMES;
  threadLayer.beginDraw();
  for (Strand st : strands) {
    int target = revealAt(st, tt);
    if (target > st.drawn) {
      drawThread(threadLayer, st, st.drawn, target);
      st.drawn = target;
    }
  }
  threadLayer.endDraw();
  image(base, 0, 0);
  image(threadLayer, 0, 0);

  if (RECORD) saveFrame("frames/reel-####.png");
  if (f >= INTRO_FRAMES + GROW_FRAMES + HOLD_FRAMES) {
    if (RECORD) {
      saveStill();
      makeMovie();
    }
    exit();
  }
}

// =====================================================================
//  THE FIGURE — its black line only
// =====================================================================

// the drawing reduced to black ink on transparency: the grey sky and
// the white of the body drop out
void makeFigureImage() {
  bg.loadPixels();
  figureImg = createImage(OUT_W, OUT_H, ARGB);
  figureImg.loadPixels();
  for (int i = 0; i < bg.pixels.length; i++) {
    int c = bg.pixels[i];
    float lum = 0.3 * ((c >> 16) & 255) + 0.59 * ((c >> 8) & 255) + 0.11 * (c & 255);
    float a = constrain((INK_LIGHT - lum) / (INK_LIGHT - INK_FULL), 0, 1);
    figureImg.pixels[i] = (round(a * 255) << 24) | 0x0B0B0B;
  }
  figureImg.updatePixels();
}

// Marks the black line, and leaves out any mark that lies wholly
// inside the SIGNATURE box.
void studyBackground() {
  bg.loadPixels();
  int w = bg.width, h = bg.height, n = w * h;
  dark = new boolean[n];
  for (int i = 0; i < n; i++) {
    int c = bg.pixels[i];
    dark[i] = max((c >> 16) & 255, (c >> 8) & 255, c & 255) < DARK_MAX;
  }
  figInk = new boolean[n];
  boolean[] seen = new boolean[n];
  int[] stack = new int[n], members = new int[n];
  for (int start = 0; start < n; start++) {
    if (!dark[start] || seen[start]) continue;
    int count = 0, top = 0;
    float x0 = 99999, y0 = 99999, x1 = -1, y1 = -1;
    stack[top++] = start;
    seen[start] = true;
    while (top > 0) {
      int i = stack[--top];
      members[count++] = i;
      int x = i % w, y = i / w;
      x0 = min(x0, x); x1 = max(x1, x); y0 = min(y0, y); y1 = max(y1, y);
      int[] nb = { x > 0 ? i - 1 : -1, x < w - 1 ? i + 1 : -1, i >= w ? i - w : -1, i < n - w ? i + w : -1 };
      for (int j : nb) {
        if (j < 0 || seen[j] || !dark[j]) continue;
        seen[j] = true;
        stack[top++] = j;
      }
    }
    boolean signature = x0 >= SIGNATURE[0] && y0 >= SIGNATURE[1] && x1 <= SIGNATURE[2] && y1 <= SIGNATURE[3];
    if (!signature) for (int k = 0; k < count; k++) figInk[members[k]] = true;
  }
}

// Follows the edge of the figure's black line into rings.
void traceFigure() {
  int w = bg.width, h = bg.height;
  boolean[] ink = dark, m = figInk;
  // every pixel edge between marked and unmarked, directed so that the
  // marked side is on the right; two edges can leave one corner
  int vw = w + 1;
  int[] nextA = new int[vw * (h + 1)], nextB = new int[vw * (h + 1)];
  java.util.Arrays.fill(nextA, -1);
  java.util.Arrays.fill(nextB, -1);
  for (int y = 0; y < h; y++) {
    for (int x = 0; x < w; x++) {
      if (!m[y * w + x]) continue;
      int tl = y * vw + x, tr = tl + 1, bl = tl + vw, br = bl + 1;
      if (y == 0 || !m[(y - 1) * w + x]) addEdge(nextA, nextB, tl, tr);
      if (x == w - 1 || !m[y * w + x + 1]) addEdge(nextA, nextB, tr, br);
      if (y == h - 1 || !m[(y + 1) * w + x]) addEdge(nextA, nextB, br, bl);
      if (x == 0 || !m[y * w + x - 1]) addEdge(nextA, nextB, bl, tl);
    }
  }
  for (int v = 0; v < nextA.length; v++) {
    while (nextA[v] != -1) {
      ArrayList<float[]> loop = new ArrayList<float[]>();
      int cur = v;
      boolean closed = false;
      for (int guard = 0; guard < 400000; guard++) {
        int nx = nextA[cur];
        if (nx == -1) break;
        nextA[cur] = nextB[cur];
        nextB[cur] = -1;
        loop.add(new float[] { cur % vw, cur / vw });
        cur = nx;
        if (cur == v) { closed = true; break; }
      }
      if (closed && loop.size() >= 30) {
        FigRing r = resampleFig(smoothRing(loop), ink, w, h);
        if (r != null) figureRings.add(r);
      }
    }
  }
  println("figure outlines found: " + figureRings.size());
}

void addEdge(int[] nextA, int[] nextB, int from, int to) {
  if (nextA[from] == -1) nextA[from] = to; else nextB[from] = to;
}

// takes the pixel staircase out of a traced edge
ArrayList<float[]> smoothRing(ArrayList<float[]> in) {
  int n = in.size();
  ArrayList<float[]> out = in;
  for (int pass = 0; pass < 2; pass++) {
    ArrayList<float[]> nx = new ArrayList<float[]>();
    for (int i = 0; i < n; i++) {
      float sx = 0, sy = 0;
      for (int d = -2; d <= 2; d++) { float[] p = out.get(((i + d) % n + n) % n); sx += p[0]; sy += p[1]; }
      nx.add(new float[] { sx / 5, sy / 5 });
    }
    out = nx;
  }
  return out;
}

// even points round a closed ring, each with the normal that points away
// from the line (the edges were followed with the line on the right)
FigRing resampleFig(ArrayList<float[]> ring, boolean[] ink, int w, int h) {
  ArrayList<float[]> out = new ArrayList<float[]>();
  float carry = 0;
  for (int i = 0; i < ring.size(); i++) {
    float[] a = ring.get(i), b = ring.get((i + 1) % ring.size());
    float len = dist(a[0], a[1], b[0], b[1]);
    float d = carry;
    while (d < len) {
      float u = d / len;
      out.add(new float[] { a[0] + (b[0] - a[0]) * u, a[1] + (b[1] - a[1]) * u });
      d += CONTOUR_SPACING;
    }
    carry = d - len;
  }
  int n = out.size();
  if (n * CONTOUR_SPACING < FIG_MIN_LENGTH) return null;
  FigRing r = new FigRing();
  r.pts = out.toArray(new float[n][]);
  r.nrm = new float[n][2];
  r.ok = new boolean[n];
  int good = 0;
  for (int k = 0; k < n; k++) {
    float[] p = r.pts[(k - 2 + n) % n], q = r.pts[(k + 2) % n];
    float dx = q[0] - p[0], dy = q[1] - p[1];
    float l = sqrt(dx * dx + dy * dy);
    if (l == 0) l = 1;
    r.nrm[k][0] = dy / l;
    r.nrm[k][1] = -dx / l;
    // if there is still black just outside, this stretch is where the
    // figure's line was cut off from a line running on: not a real outline
    int sx = (int) constrain(round(r.pts[k][0] + r.nrm[k][0] * 2.5 - 0.5), 0, w - 1);
    int sy = (int) constrain(round(r.pts[k][1] + r.nrm[k][1] * 2.5 - 0.5), 0, h - 1);
    r.ok[k] = !ink[sy * w + sx];
    if (r.ok[k]) good++;
  }
  if (good < n * 0.3) return null;
  r.weight = pow(good, 0.8);
  return r;
}


class FigRing {
  float[][] pts, nrm;      // even points round an outline; normal pointing away from the line
  boolean[] ok;            // false where the line was cut off from a line that runs on
  float weight;
}

// =====================================================================
//  THE WRITING
// =====================================================================

class Form {
  java.awt.geom.Area area;                  // canvas pixels
  java.awt.Color col;
  int row, colIdx;
}

// one piece of a letter: mirrored, turned or laid down, then cut to a band
java.awt.geom.Area piece(java.awt.font.FontRenderContext frc) {
  char letter = LETTERS.charAt(floor(random(LETTERS.length())));
  java.awt.Shape outline = font.createGlyphVector(frc, String.valueOf(letter)).getOutline();
  java.awt.geom.Rectangle2D b = outline.getBounds2D();
  java.awt.geom.AffineTransform own = new java.awt.geom.AffineTransform();
  own.translate(b.getCenterX(), b.getCenterY());
  if (random(1) < TURN) own.rotate(PI);
  if (random(1) < MIRROR) own.scale(-1, 1);
  if (random(1) < SIDEWAYS) own.rotate(random(1) < 0.5 ? HALF_PI : -HALF_PI);
  own.translate(-b.getCenterX(), -b.getCenterY());
  java.awt.geom.Area a = new java.awt.geom.Area(own.createTransformedShape(outline));
  java.awt.geom.Rectangle2D ab = a.getBounds2D();
  float f = random(BAND_MIN, BAND_MAX), h = (float) ab.getHeight();
  int where = floor(random(3));
  float top = (float) ab.getY() + (where == 0 ? 0 : where == 1 ? (1 - f) * h * 0.5 : (1 - f) * h);
  a.intersect(new java.awt.geom.Area(new java.awt.geom.Rectangle2D.Float((float) ab.getX() - 50, top, (float) ab.getWidth() + 100, f * h)));
  return a;
}

void buildGrid() {
  randomSeed(SEED + 9);
  java.awt.font.FontRenderContext frc = new java.awt.font.FontRenderContext(null, true, true);
  float cw = OUT_W / (float) COLS, ch = OUT_H / (float) ROWS;
  for (int r = 0; r < ROWS; r++) {
    for (int c = 0; c < COLS; c++) {
      // two letter pieces, fused: the second sits against one side of the first
      java.awt.geom.Area a = piece(frc);
      java.awt.geom.Area p2 = piece(frc);
      java.awt.geom.Rectangle2D b1 = a.getBounds2D(), b2 = p2.getBounds2D();
      int side = floor(random(4));
      double dx = 0, dy = 0;
      if (side == 0) dx = b1.getMaxX() - b2.getMinX() - JOIN * b2.getWidth();      // to the right
      if (side == 1) dx = b1.getMinX() - b2.getMaxX() + JOIN * b2.getWidth();      // to the left
      if (side == 2) dy = b1.getMaxY() - b2.getMinY() - JOIN * b2.getHeight();     // below
      if (side == 3) dy = b1.getMinY() - b2.getMaxY() + JOIN * b2.getHeight();     // above
      if (side < 2) dy = b1.getCenterY() - b2.getCenterY() + random(-0.25, 0.25) * b1.getHeight();
      else dx = b1.getCenterX() - b2.getCenterX() + random(-0.25, 0.25) * b1.getWidth();
      p2.transform(java.awt.geom.AffineTransform.getTranslateInstance(dx, dy));
      a.add(p2);
      if (a.isEmpty()) continue;
      java.awt.geom.Rectangle2D ab;
      // scale it to fill its cell, centred, with a little looseness
      ab = a.getBounds2D();
      float k = FILL * min(cw / (float) ab.getWidth(), ch / (float) ab.getHeight());
      java.awt.geom.AffineTransform place = new java.awt.geom.AffineTransform();
      place.translate((c + 0.5 + random(-JITTER, JITTER)) * cw, (r + 0.5 + random(-JITTER, JITTER)) * ch);
      place.rotate(random(-TILT, TILT));
      place.scale(k, k);
      place.translate(-ab.getCenterX(), -ab.getCenterY());
      Form fm = new Form();
      fm.area = a.createTransformedArea(place);
      float[] fc = rgb(FORM_COLORS[floor(random(FORM_COLORS.length))]);
      fm.col = new java.awt.Color((int) fc[0], (int) fc[1], (int) fc[2], round(INK_ALPHAS[floor(random(INK_ALPHAS.length))] * 255));
      fm.row = r;
      fm.colIdx = c;
      forms.add(fm);
    }
  }
}

void drawBase(PGraphics pg) {
  pg.background(PAPER);
  pg.pushMatrix();
  pg.scale(pg.width / (float) OUT_W);
  java.awt.Graphics2D g2 = ((processing.awt.PGraphicsJava2D) pg).g2;
  g2.setRenderingHint(java.awt.RenderingHints.KEY_ANTIALIASING, java.awt.RenderingHints.VALUE_ANTIALIAS_ON);
  for (Form fm : forms) {
    g2.setColor(fm.col);
    g2.fill(fm.area);
  }
  pg.image(figureImg, 0, 0, OUT_W, OUT_H);
  pg.popMatrix();
}

// =====================================================================
//  CONTOURS OF THE WRITTEN FORMS
// =====================================================================

class Ring {
  float[][] pts, nrm;
  boolean[] ok;            // every point: the cut is part of the abstract form
  float cx, cy;
  int form;
}

void traceForms() {
  for (int m = 0; m < forms.size(); m++) {
    java.awt.geom.Area a = forms.get(m).area;
    java.awt.geom.PathIterator it = new java.awt.geom.FlatteningPathIterator(a.getPathIterator(null), 0.4);
    float[] c = new float[6];
    ArrayList<float[]> cur = new ArrayList<float[]>();
    while (!it.isDone()) {
      int type = it.currentSegment(c);
      if (type == java.awt.geom.PathIterator.SEG_MOVETO) cur = new ArrayList<float[]>();
      if (type != java.awt.geom.PathIterator.SEG_CLOSE) cur.add(new float[] { c[0], c[1] });
      else {
        Ring r = resample(cur, forms.get(m));
        if (r != null) { r.form = m; rings.add(r); }
      }
      it.next();
    }
  }
  println(forms.size() + " forms, " + rings.size() + " outlines");
}

Ring resample(ArrayList<float[]> ring, Form fm) {
  ArrayList<float[]> out = new ArrayList<float[]>();
  float carry = 0;
  for (int i = 0; i < ring.size(); i++) {
    float[] p = ring.get(i), q = ring.get((i + 1) % ring.size());
    float len = dist(p[0], p[1], q[0], q[1]);
    float d = carry;
    while (d < len) {
      float u = d / len;
      out.add(new float[] { p[0] + (q[0] - p[0]) * u, p[1] + (q[1] - p[1]) * u });
      d += CONTOUR_SPACING;
    }
    carry = d - len;
  }
  int n = out.size();
  if (n < 8 || n * CONTOUR_SPACING < LETTER_MIN_LENGTH) return null;
  Ring r = new Ring();
  r.pts = out.toArray(new float[n][]);
  r.nrm = new float[n][2];
  r.ok = new boolean[n];
  int inside = 0, good = 0;
  for (int k = 0; k < n; k++) {
    float[] p = r.pts[(k - 2 + n) % n], q = r.pts[(k + 2) % n];
    float dx = q[0] - p[0], dy = q[1] - p[1];
    float l = sqrt(dx * dx + dy * dy);
    if (l == 0) l = 1;
    r.nrm[k][0] = dy / l;
    r.nrm[k][1] = -dx / l;
    if (fm.area.contains(r.pts[k][0] + r.nrm[k][0] * 1.5, r.pts[k][1] + r.nrm[k][1] * 1.5)) inside++;
    r.ok[k] = true;
    if (r.ok[k]) good++;
    r.cx += r.pts[k][0] / n;
    r.cy += r.pts[k][1] / n;
  }
  if (good < 8) return null;
  if (inside > n / 2) for (int k = 0; k < n; k++) { r.nrm[k][0] = -r.nrm[k][0]; r.nrm[k][1] = -r.nrm[k][1]; }
  return r;
}

// =====================================================================
//  THREADS — where they go
// =====================================================================

class Strand {
  float[] x, y, fuzzLen, fuzzAng;
  int edge, body, light, twist, fuzz;
  float tw, start, dur;
  int drawn;
}

int shade(float[] c, float k) { return color(c[0] * k, c[1] * k, c[2] * k); }
int tint(float[] c, float k) { return color(lerp(c[0], 255, k), lerp(c[1], 255, k), lerp(c[2], 255, k)); }
float[] rgb(String hx) { return new float[] { unhex(hx.substring(1, 3)), unhex(hx.substring(3, 5)), unhex(hx.substring(5, 7)) }; }

void buildStrands() {
  randomSeed(SEED + 6);
  noiseSeed(SEED + 6);
  // the outer outline of each form: the longest of its rings
  Ring[] main = new Ring[forms.size()];
  for (Ring r : rings) if (main[r.form] == null || r.pts.length > main[r.form].pts.length) main[r.form] = r;
  Ring[][] at = new Ring[ROWS][COLS];
  for (int i = 0; i < forms.size(); i++) at[forms.get(i).row][forms.get(i).colIdx] = main[i];
  float cw = OUT_W / (float) COLS, ch = OUT_H / (float) ROWS;

  // along every row
  for (int r = 0; r < ROWS; r++) {
    for (int t = 0; t < PER_ROW; t++) {
      boolean ltr = (r + t) % 2 == 0;
      ArrayList<Ring> path = new ArrayList<Ring>();
      for (int c = 0; c < COLS; c++) {
        Ring ring = at[r][ltr ? c : COLS - 1 - c];
        if (ring != null) path.add(ring);
      }
      float y = (r + 0.5 + random(-0.3, 0.3)) * ch;
      strands.add(longThread(path, ltr ? -40 : OUT_W + 40, y, ltr ? OUT_W + 40 : -40, y + random(-60, 60)));
    }
  }
  // down every column
  for (int c = 0; c < COLS; c++) {
    for (int t = 0; t < PER_COL; t++) {
      boolean down = (c + t) % 2 == 0;
      ArrayList<Ring> path = new ArrayList<Ring>();
      for (int r = 0; r < ROWS; r++) {
        Ring ring = at[down ? r : ROWS - 1 - r][c];
        if (ring != null) path.add(ring);
      }
      float x = (c + 0.5 + random(-0.3, 0.3)) * cw;
      strands.add(longThread(path, x, down ? -40 : OUT_H + 40, x + random(-60, 60), down ? OUT_H + 40 : -40));
    }
  }
  int gridThreads = strands.size();

  // the figure: every stretch of every outline, end to end
  for (FigRing ring : figureRings) {
    int n = ring.pts.length;
    int first = -1;
    for (int k = 0; k < n; k++) if (!ring.ok[k]) { first = k; break; }
    ArrayList<int[]> runs = new ArrayList<int[]>();       // start, length
    if (first == -1) runs.add(new int[] { floor(random(n)), n + 6 });
    else {
      int len = 0, start = -1;
      for (int s = 0; s <= n; s++) {
        int i = (first + s) % n;
        if (s < n && ring.ok[i]) { if (start < 0) start = i; len++; }
        else { if (len >= 12) runs.add(new int[] { start, len }); start = -1; len = 0; }
      }
    }
    for (int[] run : runs) {
      strands.add(figureThread(ring, run[0], run[1], 1));
      if (random(1) < SECOND_PASS) strands.add(figureThread(ring, (run[0] + run[1] - 1) % n, run[1], -1));
    }
  }
  println(gridThreads + " long grid threads, " + (strands.size() - gridThreads) + " figure threads");
}

// One long thread: from (x0, y0) to each ring in turn, wrapping it, then on to (x1, y1).
Strand longThread(ArrayList<Ring> path, float x0, float y0, float x1, float y1) {
  float nz = random(1000);
  float off = random(OFFSET_MIN, OFFSET_MAX);
  ArrayList<float[]> pts = new ArrayList<float[]>();
  pts.add(new float[] { x0 - (x1 - x0) * 0.01, y0 - (y1 - y0) * 0.01 });
  pts.add(new float[] { x0, y0 });
  for (Ring ring : path) {
    float[] p = pts.get(pts.size() - 1);
    int best = 0;
    float bd = 1e9f;
    for (int k = 0; k < ring.pts.length; k++) {
      float d = dist(p[0], p[1], ring.pts[k][0], ring.pts[k][1]);
      if (d < bd) { bd = d; best = k; }
    }
    travel(pts, ring.pts[best][0] + ring.nrm[best][0] * off, ring.pts[best][1] + ring.nrm[best][1] * off, nz);
    wrap(pts, ring, best, random(WRAP_MIN, WRAP_MAX), off, nz);
  }
  travel(pts, x1, y1, nz);
  Strand st = finish(pts, nz, TW_MIN, TW_MAX);
  st.start = random(0, GROW_FRAMES * 0.2);
  st.dur = GROW_FRAMES - st.start;
  return colour(st, rgb(THREAD_COLORS[floor(random(THREAD_COLORS.length))]));
}

// Round a ring from index start, `turns` times in all, at a breathing
// distance; every half turn or so it cuts across the form to another
// point of its edge and carries on from there, so the loops tangle.
void wrap(ArrayList<float[]> pts, Ring ring, int start, float turns, float off, float nz) {
  int n = ring.pts.length;
  int dir = random(1) < 0.5 ? 1 : -1;
  int total = floor(n * turns), done = 0, i0 = start;
  while (done < total) {
    int run = min(total - done, max(10, floor(n * random(0.35, 0.75))));
    for (int k = 0; k < run; k++) {
      int i = ((i0 + dir * k) % n + n) % n;
      float o = max(1, off + (noise((done + k) * 0.05, nz) - 0.5) * 2 * WOBBLE + (done + k) / (float) n * SPREAD);
      pts.add(new float[] { ring.pts[i][0] + ring.nrm[i][0] * o, ring.pts[i][1] + ring.nrm[i][1] * o });
    }
    done += run;
    if (done >= total) break;
    // across the form
    i0 = ((i0 + dir * run + floor(random(0.3, 0.7) * n)) % n + n) % n;
    if (random(1) < 0.5) dir = -dir;
    travel(pts, ring.pts[i0][0] + ring.nrm[i0][0] * off, ring.pts[i0][1] + ring.nrm[i0][1] * off, nz);
  }
}

// One stretch of the figure's outline, end to end.
Strand figureThread(FigRing ring, int start, int len, int dir) {
  float nz = random(1000);
  float off = random(2, 7);
  int n = ring.pts.length;
  ArrayList<float[]> pts = new ArrayList<float[]>();
  for (int k = 0; k < len; k++) {
    int i = ((start + dir * k) % n + n) % n;
    float lift = min(1, k / LIFT);
    float o = max(1, (off + (noise(k * 0.03, nz) - 0.5) * 2 * WOBBLE) * lift);
    pts.add(new float[] { ring.pts[i][0] + ring.nrm[i][0] * o, ring.pts[i][1] + ring.nrm[i][1] * o });
  }
  Strand st = finish(pts, nz, FIG_TW_MIN, FIG_TW_MAX);
  st.start = random(0, GROW_FRAMES * 0.55);
  st.dur = GROW_FRAMES - st.start;
  return colour(st, rgb(FIGURE_COLORS[floor(random(FIGURE_COLORS.length))]));
}

// steer towards a point, wandering a little on the way
void travel(ArrayList<float[]> pts, float tx, float ty, float nz) {
  float[] p = pts.get(pts.size() - 1), q = pts.get(max(0, pts.size() - 3));
  float x = p[0], y = p[1], a = atan2(p[1] - q[1], p[0] - q[0]);
  for (int j = 0; j < 900 && dist(x, y, tx, ty) > STEP_LEN * 2; j++) {
    float da = atan2(ty - y, tx - x) - a;
    while (da > PI) da -= TWO_PI;
    while (da < -PI) da += TWO_PI;
    a += constrain(da, -TRAVEL_TURN, TRAVEL_TURN) + (noise(x * FLOW_SCALE, y * FLOW_SCALE, nz) - 0.5) * 0.5;
    x += cos(a) * STEP_LEN;
    y += sin(a) * STEP_LEN;
    pts.add(new float[] { x, y });
  }
}

// peel away into the current, end in a curl, and soften the corners
Strand finish(ArrayList<float[]> pts, float nz, float twMin, float twMax) {
  if (pts.size() < 2) pts.add(new float[] { pts.get(0)[0] + 1, pts.get(0)[1] });
  float[] last = pts.get(pts.size() - 1), prev = pts.get(pts.size() - 2);
  float x = last[0], y = last[1], a = atan2(last[1] - prev[1], last[0] - prev[0]);
  int peel = floor(random(PEEL_MIN, PEEL_MAX));
  float curlDir = random(1) < 0.5 ? -1 : 1;
  int curlFrom = floor(peel * random(0.55, 0.8));
  for (int j = 0; j < peel; j++) {
    a += (noise(x * FLOW_SCALE, y * FLOW_SCALE, nz) - 0.5) * 2 * FLOW_TURN;
    if (j > curlFrom) { float u = (j - curlFrom) / (float) (peel - curlFrom); a += curlDir * u * u * CURL; }
    x += cos(a) * STEP_LEN;
    y += sin(a) * STEP_LEN;
    pts.add(new float[] { x, y });
  }
  Strand st = new Strand();
  int m = pts.size();
  st.x = new float[m];
  st.y = new float[m];
  st.fuzzLen = new float[m];
  st.fuzzAng = new float[m];
  st.tw = random(twMin, twMax);
  for (int k = 0; k < m; k++) {
    float sx = 0, sy = 0;
    int c = 0;
    for (int q = max(0, k - SMOOTH); q <= min(m - 1, k + SMOOTH); q++) { sx += pts.get(q)[0]; sy += pts.get(q)[1]; c++; }
    st.x[k] = sx / c;
    st.y[k] = sy / c;
    st.fuzzLen[k] = random(1) < 0.3 ? random(st.tw * 0.8, st.tw * 2.6) * (random(1) < 0.5 ? 1 : -1) : 0;
    st.fuzzAng[k] = random(-0.9, 0.9);
  }
  return st;
}

Strand colour(Strand st, float[] c) {
  st.edge = shade(c, 0.62);
  st.body = color(c[0], c[1], c[2]);
  st.light = tint(c, 0.55);
  st.twist = shade(c, 0.42);
  st.fuzz = tint(c, 0.25);
  return st;
}

int revealAt(Strand st, float frame) {
  float u = constrain((frame - st.start) / st.dur, 0, 1);
  return floor(u * (st.x.length - 1));
}

// =====================================================================
//  THREADS — what they look like
// =====================================================================

void poly(PGraphics g, Strand st, int a, int b, float ox, float oy) {
  g.beginShape();
  for (int i = a; i <= b; i++) g.vertex(st.x[i] + ox, st.y[i] + oy);
  g.endShape();
}

// Lays down points a..b of one thread in short stitches, so that where
// threads cross, the later one sits on top and drops its shadow.
void drawThread(PGraphics g, Strand st, int a, int b) {
  int n = st.x.length;
  float tw = st.tw;
  g.pushMatrix();
  g.scale(g.width / (float) OUT_W);
  g.noFill();
  g.strokeJoin(ROUND);
  for (int s = a; s < b; s += CHUNK) {
    int e = min(b, s + CHUNK);
    int s0 = max(0, s - OVERLAP);

    // shadow
    g.strokeCap(SQUARE);
    g.stroke(0, 22);
    g.strokeWeight(tw * 1.8);
    poly(g, st, s, e, tw * 0.30, tw * 0.44);
    g.stroke(0, 34);
    g.strokeWeight(tw * 1.2);
    poly(g, st, s, e, tw * 0.22, tw * 0.32);

    // fibres that escape the twist
    g.strokeCap(ROUND);
    g.stroke(st.fuzz, 200);
    g.strokeWeight(0.6);
    for (int i = max(1, s0); i < e && i < n - 1; i++) {
      if (st.fuzzLen[i] == 0) continue;
      float ta = atan2(st.y[i + 1] - st.y[i - 1], st.x[i + 1] - st.x[i - 1]);
      float side = st.fuzzLen[i] > 0 ? 1 : -1;
      float na = ta + side * (HALF_PI + st.fuzzAng[i]);
      float bx = st.x[i] + cos(ta + side * HALF_PI) * tw * 0.35;
      float by = st.y[i] + sin(ta + side * HALF_PI) * tw * 0.35;
      float len = abs(st.fuzzLen[i]);
      g.bezier(bx, by,
               bx + cos(na) * len * 0.5, by + sin(na) * len * 0.5,
               bx + cos(na + 0.6) * len * 0.8, by + sin(na + 0.6) * len * 0.8,
               bx + cos(na + 0.9) * len, by + sin(na + 0.9) * len);
    }

    // body
    g.stroke(st.edge);
    g.strokeWeight(tw);
    poly(g, st, s0, e, 0, 0);
    g.stroke(st.body);
    g.strokeWeight(tw * 0.76);
    poly(g, st, s0, e, 0, 0);
    g.stroke(st.light, 190);
    g.strokeWeight(tw * 0.26);
    poly(g, st, s0, e, -tw * 0.15, -tw * 0.17);

    // the twist of the ply
    g.stroke(st.twist, 130);
    g.strokeWeight(0.7);
    g.strokeCap(SQUARE);
    for (int i = max(1, s0); i < e && i < n - 1; i++) {
      if (i % 2 != 0) continue;
      float ta = atan2(st.y[i + 1] - st.y[i - 1], st.x[i + 1] - st.x[i - 1]) + 0.95;
      float hl = tw * 0.36;
      g.line(st.x[i] - cos(ta) * hl, st.y[i] - sin(ta) * hl, st.x[i] + cos(ta) * hl, st.y[i] + sin(ta) * hl);
    }
  }
  g.popMatrix();
}

// =====================================================================
//  EXPORT
// =====================================================================

void saveStill() {
  PGraphics big = createGraphics(OUT_W * STILL_SCALE, OUT_H * STILL_SCALE);
  big.beginDraw();
  drawBase(big);
  for (Strand st : strands) drawThread(big, st, 0, st.x.length - 1);
  big.endDraw();
  big.save(sketchPath("output/written_figure_" + big.width + "x" + big.height + ".png"));
}

void makeMovie() {
  try {
    ProcessBuilder pb = new ProcessBuilder(
      "ffmpeg", "-y", "-framerate", str(FPS),
      "-i", sketchPath("frames/reel-%04d.png"),
      "-c:v", "libx264", "-pix_fmt", "yuv420p", "-crf", "16",
      "-movflags", "+faststart",
      sketchPath("output/written_figure_reel.mp4"));
    pb.inheritIO();
    pb.start().waitFor();
  }
  catch (Exception e) {
    println("ffmpeg not found - use Tools > Movie Maker on the frames folder (" + FPS + " fps)");
  }
}
