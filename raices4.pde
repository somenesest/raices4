ArrayList<Raiz> raices;

// =====================
// CONFIGURACIÓN GENERAL
// =====================
int numeroDeNodos = 3;
int raicesPorNodo = 100;

float separacionBase = 6;
float variacion = 20;
float velocidadRuido = 0.5;

int ladosTubo = 6;       // low poly PS1
float radioTubo = 0.6;

// =====================
// MEZCLA CROMÁTICA
// =====================
float distanciaMezcla = 30;
float fuerzaMezcla = 100;

// =====================
// PALETAS DINÁMICAS
// =====================
float[][] rangosHue;    // [nodo][min/max]
float anchoRango = 60;

// =====================

void setup() {
  fullScreen(P3D);
  background(0);
  smooth(8);

  colorMode(HSB, 360, 100, 100);
  noLights();

  raices = new ArrayList<Raiz>();
  iniciarSistema();
}

// =====================
// INICIO / RESET
// =====================
void iniciarSistema() {
  raices.clear();
  background(0);

  rangosHue = new float[numeroDeNodos][2];

  for (int i = 0; i < numeroDeNodos; i++) {
    float centro = random(360);
    rangosHue[i][0] = (centro - anchoRango * 0.5 + 360) % 360;
    rangosHue[i][1] = (centro + anchoRango * 0.5) % 360;
  }

  float baseAncha = width * 0.5;
  float alturaTriangulo = height * 0.4;

  crearNodo(0, -baseAncha / 2,  alturaTriangulo / 2);
  crearNodo(1,  baseAncha / 2,  alturaTriangulo / 2);
  crearNodo(2,  0,             -alturaTriangulo / 2);
}

void crearNodo(int id, float cx, float cy) {
  float cz = 0;

  for (int j = 0; j < raicesPorNodo; j++) {
    raices.add(new Raiz(cx, cy, cz, id));
  }
}

void draw() {
  translate(width/2, height/2, 0);

  boolean todasTerminadas = true;

  for (Raiz r : raices) {
    r.crecer();
    r.dibujar();

    if (r.longitud < r.maxLongitud) {
      todasTerminadas = false;
    }
  }

  if (todasTerminadas) {
    iniciarSistema();
  }
}

// =====================
// NIEBLA LOCAL POR NODO
// =====================
float calcularNiebla(PVector p, PVector origen) {
  float d = PVector.dist(p, origen);
  return constrain(map(d, 150, 900, 1, 0), 0, 1);
}

// =====================
// MEZCLA DE HUE CIRCULAR
// =====================
float mezclarHue(float h1, float h2, float t) {
  float d = ((h2 - h1 + 540) % 360) - 180;
  return (h1 + d * t + 360) % 360;
}

// =====================
// CLASE RAIZ
// =====================
class Raiz {
  PVector pos;
  PVector prevPos;
  PVector dir;
  PVector origen;

  int nodoID;

  float velocidad;
  float longitud;
  float maxLongitud;
  float grosor;
  float offsetRuido;

  color colorBase;
  float colorOffset;

  Raiz(float x, float y, float z, int id) {
    nodoID = id;

    pos = new PVector(x, y, z);
    prevPos = pos.copy();
    origen = new PVector(x, y, z);

    dir = PVector.random3D();
    velocidad = random(0.5, 2);
    longitud = 0;
    maxLongitud = random(500, 3000);
    grosor = random(0.5, 1.5);
    offsetRuido = random(1000);
    colorOffset = random(1000);

    float hMin = rangosHue[nodoID][0];
    float hMax = rangosHue[nodoID][1];

    float h = mezclarHue(hMin, hMax, random(1));
    float s = random(40, 80);
    float b = random(40, 90);

    colorBase = color(h, s, b);
  }

  void crecer() {
    if (longitud < maxLongitud) {
      prevPos = pos.copy();

      PVector ruido = PVector.random3D();
      ruido.mult(0.2);
      dir.add(ruido);
      dir.normalize();

      PVector paso = PVector.mult(dir, velocidad);
      pos.add(paso);
      longitud += velocidad;
    }
  }

  void dibujar() {
    float n = noise(offsetRuido + longitud * velocidadRuido);
    float separacionActual = separacionBase + map(n, 0, 1, -variacion, variacion);
    separacionActual = max(1.5, separacionActual);

    float radio = radioTubo * grosor;

    float ruidoColor = noise(colorOffset + longitud * 0.05);
    float h = (hue(colorBase) + map(ruidoColor, 0, 1, -20, 20) + longitud * 0.05) % 360;
    float s = saturation(colorBase);
    float b = brightness(colorBase) * map(ruidoColor, 0, 1, 0.7, 1.1);

    for (Raiz otra : raices) {
      if (otra == this) continue;
      if (otra.nodoID == nodoID) continue;

      float d = PVector.dist(pos, otra.pos);

      if (d < distanciaMezcla) {
        float t = map(d, distanciaMezcla, 0, 0, fuerzaMezcla);
        t = constrain(t, 0, fuerzaMezcla);

        float hOtra = hue(otra.colorBase);

        h = mezclarHue(h, hOtra, t);
        s *= (1.0 - t * 0.4);
      }
    }

    float fog = calcularNiebla(pos, origen);

    noStroke();
    fill(h, s * fog, b * fog);

    dibujarTubo(prevPos, pos, radio, ladosTubo);

    PVector ref = abs(dir.y) < 0.99 ? new PVector(0, 1, 0) : new PVector(1, 0, 0);
    PVector perpendicular = dir.cross(ref).normalize();
    perpendicular.mult(separacionActual);

    PVector prevSec = PVector.add(prevPos, perpendicular);
    PVector posSec  = PVector.add(pos, perpendicular);

    fill((h + 10) % 360, s * 0.9 * fog, b * 0.9 * fog);
    dibujarTubo(prevSec, posSec, radio * 0.8, ladosTubo);
  }
}

// =====================
// TUBO LOW POLY PS1
// =====================
void dibujarTubo(PVector a, PVector b, float r, int lados) {
  PVector eje = PVector.sub(b, a).normalize();

  PVector ref = abs(eje.y) < 0.99 ? new PVector(0, 1, 0) : new PVector(1, 0, 0);
  PVector u = eje.cross(ref).normalize();
  PVector v = eje.cross(u).normalize();

  float time = frameCount * 0.1;

  beginShape(QUAD_STRIP);
  for (int i = 0; i <= lados; i++) {
    float ang = TWO_PI * i / lados;

    float cx = cos(ang) * r;
    float cy = sin(ang) * r;

    float deform = map(noise(ang * 3 + time), 0, 1, 0.75, 1.25);

    PVector offset = PVector.add(
      PVector.mult(u, cx * deform),
      PVector.mult(v, cy * deform)
    );

    float jx = (noise(time + i * 20) - 0.5);
    float jy = (noise(time + i * 30 + 100) - 0.5);
    float jz = (noise(time + i * 40 + 200) - 0.5);

    offset.add(jx, jy, jz);

    offset.x = floor(offset.x * 10) / 50.0;
    offset.y = floor(offset.y * 10) / 50.0;
    offset.z = floor(offset.z * 10) / 50.0;

    PVector p1 = PVector.add(a, offset);
    PVector p2 = PVector.add(b, offset);

    vertex(p1.x, p1.y, p1.z);
    vertex(p2.x, p2.y, p2.z);
  }
  endShape();
}
