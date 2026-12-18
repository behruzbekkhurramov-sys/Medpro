import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:webview_flutter/webview_flutter.dart';

typedef BoneRow = Map<String, dynamic>;
typedef RowList = List<BoneRow>;
typedef StrList = List<String>;
typedef IntMap = Map<int, int>;
typedef StrSet = Set<String>;

const String supabaseUrl = 'https://ewbipnjygijvyczfcflr.supabase.co';
const String supabaseAnonKey = 'sb_publishable_ZJohUyjXyX6tiDrRieKh3A_tdJfAWLy';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(url: supabaseUrl, anonKey: supabaseAnonKey);
  runApp(const ProMedApp());
}

class ProMedApp extends StatelessWidget {
  const ProMedApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ProMED — Osteologiya',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: const Color(0xFF1565C0),
        useMaterial3: true,
      ),
      home: const BonesHomeScreen(),
    );
  }
}

class BonesHomeScreen extends StatefulWidget {
  const BonesHomeScreen({super.key});

  @override
  State<BonesHomeScreen> createState() => _BonesHomeScreenState();
}

class _BonesHomeScreenState extends State<BonesHomeScreen> {
  final _supabase = Supabase.instance.client;
  RowList _bones = [];
  bool _loading = true;
  String? _error;
  String _search = '';
  String _selectedCategory = 'Barchasi';

  @override
  void initState() {
    super.initState();
    _loadBones();
  }

  Future<void> _loadBones() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await _supabase
          .from('bones')
          .select('*')
          .order('id', ascending: true);
      setState(() {
        _bones = RowList.from(data);
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final categories = StrSet()..add('Barchasi');
    for (final b in _bones) {
      final sub = (b['subcategory'] ?? '').toString();
      if (sub.isNotEmpty) categories.add(sub);
    }

    final filtered = _bones.where((b) {
      final uz = (b['name_uz'] ?? '').toString().toLowerCase();
      final lat = (b['name_latin'] ?? '').toString().toLowerCase();
      final sub = (b['subcategory'] ?? '').toString();
      final matchSearch =
          uz.contains(_search.toLowerCase()) ||
          lat.contains(_search.toLowerCase());
      final matchCat =
          _selectedCategory == 'Barchasi' || sub == _selectedCategory;
      return matchSearch && matchCat;
    }).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('ProMED • Osteologiya')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const InteractiveSkeletonScreen(),
            ),
          );
        },
        icon: const Icon(Icons.accessibility_new),
        label: const Text('3D Skelet'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      color: Colors.red,
                      size: 42,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Ma\'lumotlarni yuklashda xatolik:\n$_error',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: _loadBones,
                      child: const Text('Qayta urinish'),
                    ),
                  ],
                ),
              ),
            )
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
                  child: TextField(
                    decoration: InputDecoration(
                      hintText: 'Suyak qidirish (o‘zbekcha / lotincha)...',
                      prefixIcon: const Icon(Icons.search),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      isDense: true,
                    ),
                    onChanged: (v) => setState(() => _search = v),
                  ),
                ),
                SizedBox(
                  height: 44,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    children: categories.map((cat) {
                      final selected = cat == _selectedCategory;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(cat),
                          selected: selected,
                          onSelected: (_) =>
                              setState(() => _selectedCategory = cat),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 6),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 84),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final bone = filtered[index];
                      final isPro = bone['is_3d_pro'] == true;
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          leading: CircleAvatar(
                            child: Text('${bone['id'] ?? index + 1}'),
                          ),
                          title: Text(
                            bone['name_uz'] ?? '',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            '${bone['name_latin'] ?? ''} • ${bone['subcategory'] ?? ''}',
                          ),
                          trailing: isPro
                              ? const Chip(
                                  label: Text('3D PRO'),
                                  visualDensity: VisualDensity.compact,
                                )
                              : const Icon(Icons.chevron_right),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => BoneDetailScreen(bone: bone),
                              ),
                            );
                          },
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }
}

class BoneDetailScreen extends StatefulWidget {
  final BoneRow bone;
  const BoneDetailScreen({super.key, required this.bone});

  @override
  State<BoneDetailScreen> createState() => _BoneDetailScreenState();
}

class _BoneDetailScreenState extends State<BoneDetailScreen> {
  final _supabase = Supabase.instance.client;
  RowList _quizzes = [];
  bool _loadingQuiz = true;
  final IntMap _selectedAnswers = {};

  @override
  void initState() {
    super.initState();
    _loadQuizzes();
  }

  Future<void> _loadQuizzes() async {
    try {
      final data = await _supabase
          .from('bone_quizzes')
          .select('*')
          .eq('bone_id', widget.bone['id'])
          .order('question_order', ascending: true);
      setState(() {
        _quizzes = RowList.from(data);
        _loadingQuiz = false;
      });
    } catch (_) {
      setState(() => _loadingQuiz = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.bone;
    return Scaffold(
      appBar: AppBar(title: Text(b['name_uz'] ?? 'Suyak')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            color: const Color(0xFF1565C0),
            child: ListTile(
              leading: const Icon(
                Icons.view_in_ar,
                color: Colors.white,
                size: 32,
              ),
              title: const Text(
                '3D Anatomik Atlasda ko‘rish',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              subtitle: Text(
                b['name_latin'] ?? '',
                style: const TextStyle(color: Colors.white70),
              ),
              trailing: const Icon(
                Icons.arrow_forward_ios,
                color: Colors.white,
              ),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const InteractiveSkeletonScreen(),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 16),
          _section('Ta’rif', b['definition']),
          _section('Anatomik tuzilishi', b['anatomy_parts']),
          _section('Muhim nuqtalar', b['clinical_landmarks']),
          _section('Rentgenoanatomiya', b['radiology']),
          _section('Klinik kasalliklar', b['pathologies']),
          const Divider(height: 32),
          const Text(
            'Tezkor test',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          if (_loadingQuiz)
            const Center(child: CircularProgressIndicator())
          else if (_quizzes.isEmpty)
            const Text('Test savollari topilmadi.')
          else
            ..._quizzes.asMap().entries.map((entry) {
              final qIdx = entry.key;
              final q = entry.value;
              final options = StrList.from(q['options'] ?? []);
              final correct = q['correct_index'] as int? ?? 0;
              final picked = _selectedAnswers[qIdx];

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${qIdx + 1}. ${q['question'] ?? ''}',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 8),
                      ...options.asMap().entries.map((optEntry) {
                        final oIdx = optEntry.key;
                        final oText = optEntry.value;
                        Color? tileColor;
                        if (picked != null) {
                          if (oIdx == correct) {
                            tileColor = Colors.green.withValues(alpha: 0.2);
                          } else if (oIdx == picked) {
                            tileColor = Colors.red.withValues(alpha: 0.2);
                          }
                        }
                        return Container(
                          margin: const EdgeInsets.only(bottom: 6),
                          decoration: BoxDecoration(
                            color: tileColor,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.black12),
                          ),
                          child: ListTile(
                            dense: true,
                            title: Text(oText),
                            onTap: () {
                              setState(() => _selectedAnswers[qIdx] = oIdx);
                            },
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _section(String title, dynamic content) {
    final text = (content ?? '').toString().trim();
    if (text.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(text, style: const TextStyle(height: 1.45)),
        ],
      ),
    );
  }
}

class InteractiveSkeletonScreen extends StatefulWidget {
  const InteractiveSkeletonScreen({super.key});

  @override
  State<InteractiveSkeletonScreen> createState() =>
      _InteractiveSkeletonScreenState();
}

class _InteractiveSkeletonScreenState extends State<InteractiveSkeletonScreen> {
  late final WebViewController _controller;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController();
    if (!kIsWeb) {
      _controller
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setBackgroundColor(const Color(0xFF14181F));
    }
    _controller.loadHtmlString(_buildHtml());
  }

  String _buildHtml() {
    return '''
<!DOCTYPE html>
<html lang="uz">
<head>
<meta charset="UTF-8" />
<meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no" />
<style>
  * { box-sizing: border-box; margin: 0; padding: 0; user-select: none; }
  body {
    background: radial-gradient(circle at center, #232934 0%, #0F1319 100%);
    overflow: hidden;
    font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif;
    color: #fff;
  }
  #canvas-container { width: 100vw; height: 100vh; }
  #loader {
    position: fixed; top: 14px; left: 50%; transform: translateX(-50%);
    background: rgba(17, 21, 28, 0.90);
    border: 1px solid rgba(255,255,255,0.14);
    padding: 8px 16px; border-radius: 20px;
    font-size: 13px; display: flex; align-items: center; gap: 10px;
    z-index: 20;
  }
  .spinner {
    width: 14px; height: 14px; border: 2px solid #ff9800;
    border-top-color: transparent; border-radius: 50%;
    animation: spin 0.8s linear infinite;
  }
  @keyframes spin { to { transform: rotate(360deg); } }
  #hud {
    position: fixed; bottom: 0; left: 0; right: 0;
    background: linear-gradient(to top, rgba(13,17,23,0.97) 75%, rgba(13,17,23,0));
    padding: 18px 16px 22px;
    display: flex; flex-direction: column; align-items: center;
    z-index: 15;
  }
  .tools { display: flex; gap: 10px; margin-bottom: 12px; }
  .btn {
    background: rgba(255,255,255,0.09);
    border: 1px solid rgba(255,255,255,0.15);
    color: #E6EDF3; padding: 8px 14px; border-radius: 12px;
    font-size: 12.5px; font-weight: 600; cursor: pointer;
  }
  .btn.active { background: #FF9800; color: #111; border-color: #FF9800; }
  .btn:disabled { opacity: 0.4; }
  #bone-uz { font-size: 18px; font-weight: 700; text-align: center; color: #FFFFFF; margin-bottom: 3px; }
  #bone-lat { font-size: 13.5px; font-style: italic; color: #9BA3AF; text-align: center; }
</style>
</head>
<body>
  <div id="loader"><div class="spinner"></div><span id="load-text">3D Skelet yuklanmoqda...</span></div>
  <div id="canvas-container"></div>

  <div id="hud">
    <div class="tools">
      <button class="btn" id="btn-hide" disabled onclick="hideSelected()">👁 Yashirish</button>
      <button class="btn" id="btn-xray" onclick="toggleXray()">🦴 Rentgen (X-Ray)</button>
      <button class="btn" id="btn-reset" onclick="resetAll()">↺ Qaytarish</button>
    </div>
    <div id="bone-uz">Suyak ustiga bosing</div>
    <div id="bone-lat">346 ta suyak • Aylantirish va yaqinlashtirish mumkin</div>
  </div>

<script src="https://cdn.jsdelivr.net/npm/three@0.147.0/build/three.min.js"></script>
<script src="https://cdn.jsdelivr.net/npm/three@0.147.0/examples/js/controls/OrbitControls.js"></script>
<script src="https://cdn.jsdelivr.net/npm/three@0.147.0/examples/js/loaders/GLTFLoader.js"></script>
<script src="https://cdn.jsdelivr.net/npm/three@0.147.0/examples/js/loaders/DRACOLoader.js"></script>

<script>
const STORAGE_ROOT = "https://ewbipnjygijvyczfcflr.supabase.co/storage/v1/object/public/3d-models/";
const BASE_URLS = [STORAGE_ROOT + "bones/", STORAGE_ROOT];

const BONE_NAMES = {
  "FJ3309": ["Ensa suyagi", "Os occipitale"],
  "FJ3200": ["Peshona suyagi", "Os frontale"],
  "FJ3380": ["O‘ng tepa suyagi", "Os parietale dextrum"],
  "FJ3274": ["Chap tepa suyagi", "Os parietale sinistrum"],
  "FJ3386": ["O‘ng chakka suyagi", "Os temporale dextrum"],
  "FJ3281": ["Chap chakka suyagi", "Os temporale sinistrum"],
  "FJ3394": ["Ponasimon suyak", "Os sphenoidale"],
  "FJ3199": ["G‘alvirsimon suyak", "Os ethmoidale"],
  "FJ3375": ["O‘ng yuqori jag‘ suyagi", "Maxilla dextra"],
  "FJ3269": ["Chap yuqori jag‘ suyagi", "Maxilla sinistra"],
  "FJ3289": ["Pastki jag‘ suyagi", "Mandibula"],
  "FJ3392": ["O‘ng yonoq suyagi", "Os zygomaticum dextrum"],
  "FJ3287": ["Chap yonoq suyagi", "Os zygomaticum sinistrum"],
  "FJ3379": ["O‘ng tanglay suyagi", "Os palatinum dextrum"],
  "FJ3273": ["Chap tanglay suyagi", "Os palatinum sinistrum"],
  "FJ3378": ["O‘ng burun suyagi", "Os nasale dextrum"],
  "FJ3272": ["Chap burun suyagi", "Os nasale sinistrum"],
  "FJ3371": ["O‘ng ko‘z yoshi suyagi", "Os lacrimale dextrum"],
  "FJ3265": ["Chap ko‘z yoshi suyagi", "Os lacrimale sinistrum"],
  "FJ3395": ["Dimog‘ suyagi", "Vomer"],
  "FJ2772": ["Tilosti suyagi", "Os hyoideum"],
  "FJ3201": ["Tilosti suyagi", "Os hyoideum"]
};

const container = document.getElementById('canvas-container');
const scene = new THREE.Scene();

const camera = new THREE.PerspectiveCamera(45, window.innerWidth / window.innerHeight, 0.1, 10000);
camera.position.set(0, 0.9, 2.4);

const renderer = new THREE.WebGLRenderer({ antialias: true, alpha: true });
renderer.setSize(window.innerWidth, window.innerHeight);
renderer.setPixelRatio(Math.min(window.devicePixelRatio, 2));
renderer.outputEncoding = THREE.sRGBEncoding;
renderer.toneMapping = THREE.ACESFilmicToneMapping;
renderer.toneMappingExposure = 1.05;
container.appendChild(renderer.domElement);

scene.add(new THREE.HemisphereLight(0xfff7ea, 0x2a3240, 0.55));
const keyLight = new THREE.DirectionalLight(0xfff6e5, 0.95);
keyLight.position.set(2.5, 4.0, 3.5);
scene.add(keyLight);
const rimLight = new THREE.DirectionalLight(0xc4dcff, 0.45);
rimLight.position.set(-3.0, 1.5, -3.0);
scene.add(rimLight);

const controls = new THREE.OrbitControls(camera, renderer.domElement);
controls.enableDamping = true;
controls.dampingFactor = 0.07;

const skeletonGroup = new THREE.Group();
scene.add(skeletonGroup);

const ivoryFallbackMat = new THREE.MeshStandardMaterial({
  color: 0xDFD1B4,
  roughness: 0.60,
  metalness: 0.04
});

const allBoneMeshes = [];
let selectedBone = null;
let xrayMode = false;

function getBoneLabel(code) {
  if (BONE_NAMES[code]) return BONE_NAMES[code];
  const num = parseInt(code.replace("FJ", ""), 10);
  if (num >= 1254 && num <= 1281) return ["Doimiy tish (" + code + ")", "Dens permanens"];
  return ["Suyak elementi (" + code + ")", "Os humanum • BodyParts3D"];
}

function registerMesh(child, fallbackCode) {
  const rawName = (child.name || fallbackCode || "").split(".")[0].split("_")[0];
  child.userData.code = rawName.startsWith("FJ") ? rawName : (fallbackCode || rawName);
  if (!child.material || !child.material.color) {
    child.material = ivoryFallbackMat.clone();
  }
  child.userData.origMat = child.material;
  allBoneMeshes.push(child);
}

function selectBone(mesh) {
  if (selectedBone) {
    selectedBone.material = selectedBone.userData.origMat;
  }
  selectedBone = mesh;
  if (!mesh) {
    document.getElementById('bone-uz').innerText = "Suyak ustiga bosing";
    document.getElementById('bone-lat').innerText = "346 ta suyak • Aylantirish va yaqinlashtirish mumkin";
    document.getElementById('btn-hide').disabled = true;
    applyXrayState();
    return;
  }

  const hlMat = mesh.userData.origMat.clone();
  hlMat.color = new THREE.Color(0xFF9800);
  hlMat.emissive = new THREE.Color(0x663300);
  hlMat.transparent = false;
  hlMat.opacity = 1.0;
  mesh.material = hlMat;

  const [uz, lat] = getBoneLabel(mesh.userData.code);
  document.getElementById('bone-uz').innerText = uz;
  document.getElementById('bone-lat').innerText = lat;
  document.getElementById('btn-hide').disabled = false;
  applyXrayState();
}

function hideSelected() {
  if (!selectedBone) return;
  selectedBone.visible = false;
  selectBone(null);
}

function toggleXray() {
  xrayMode = !xrayMode;
  document.getElementById('btn-xray').classList.toggle('active', xrayMode);
  applyXrayState();
}

function applyXrayState() {
  allBoneMeshes.forEach(m => {
    if (m === selectedBone) return;
    if (xrayMode) {
      const xMat = m.userData.origMat.clone();
      xMat.transparent = true;
      xMat.opacity = 0.18;
      xMat.depthWrite = false;
      m.material = xMat;
    } else {
      m.material = m.userData.origMat;
    }
  });
}

function resetAll() {
  xrayMode = false;
  document.getElementById('btn-xray').classList.remove('active');
  allBoneMeshes.forEach(m => {
    m.visible = true;
    m.material = m.userData.origMat;
  });
  selectBone(null);
  fitCamera();
}

function fitCamera() {
  const box = new THREE.Box3().setFromObject(skeletonGroup);
  if (box.isEmpty()) return;
  const center = box.getCenter(new THREE.Vector3());
  const size = box.getSize(new THREE.Vector3());
  const maxDim = Math.max(size.x, size.y, size.z);
  const fov = camera.fov * (Math.PI / 180);
  const cameraZ = Math.abs(maxDim / 2 / Math.tan(fov / 2)) * 1.35;

  controls.target.copy(center);
  camera.position.set(center.x, center.y, center.z + cameraZ);
  camera.near = maxDim / 1000;
  camera.far = maxDim * 20;
  camera.updateProjectionMatrix();
  controls.update();
}

const raycaster = new THREE.Raycaster();
const pointer = new THREE.Vector2();
let downX = 0, downY = 0;

renderer.domElement.addEventListener('pointerdown', e => {
  downX = e.clientX; downY = e.clientY;
});

renderer.domElement.addEventListener('pointerup', e => {
  if (Math.hypot(e.clientX - downX, e.clientY - downY) > 6) return;
  pointer.x = (e.clientX / window.innerWidth) * 2 - 1;
  pointer.y = -(e.clientY / window.innerHeight) * 2 + 1;
  raycaster.setFromCamera(pointer, camera);
  const hits = raycaster.intersectObjects(allBoneMeshes.filter(m => m.visible), false);
  if (hits.length > 0) {
    selectBone(hits[0].object);
  } else {
    selectBone(null);
  }
});

async function initAtlas() {
  const loader = new THREE.GLTFLoader();
  const draco = new THREE.DRACOLoader();
  draco.setDecoderPath('https://cdn.jsdelivr.net/npm/three@0.147.0/examples/js/libs/draco/');
  loader.setDRACOLoader(draco);

  for (const url of BASE_URLS) {
    try {
      const head = await fetch(url + "skeleton_atlas.glb", { method: 'HEAD' });
      if (head.ok) {
        document.getElementById('load-text').innerText = "Skelet ochilmoqda...";
        await new Promise((resolve, reject) => {
          loader.load(url + "skeleton_atlas.glb", gltf => {
            gltf.scene.traverse(child => {
              if (child.isMesh) registerMesh(child, child.name);
            });
            skeletonGroup.add(gltf.scene);
            resolve();
          }, xhr => {
            if (xhr.total) {
              const pct = Math.round((xhr.loaded / xhr.total) * 100);
              document.getElementById('load-text').innerText = `Yuklanmoqda: \${pct}%`;
            }
          }, reject);
        });
        fitCamera();
        document.getElementById('loader').style.display = 'none';
        return;
      }
    } catch (_) {}
  }

  let baseUrl = BASE_URLS[0];
  let manifest = null;
  for (const url of BASE_URLS) {
    try {
      const res = await fetch(url + "bones_manifest.json");
      if (res.ok) { manifest = await res.json(); baseUrl = url; break; }
    } catch (_) {}
  }

  if (!manifest) {
    document.getElementById('load-text').innerText = "3D model fayli topilmadi!";
    return;
  }

  let loaded = 0;
  const total = manifest.length;
  const BATCH = 20;

  for (let i = 0; i < total; i += BATCH) {
    const chunk = manifest.slice(i, i + BATCH);
    await Promise.all(chunk.map(item => new Promise(resolve => {
      loader.load(baseUrl + item.file, gltf => {
        gltf.scene.traverse(child => {
          if (child.isMesh) registerMesh(child, item.code);
        });
        skeletonGroup.add(gltf.scene);
        loaded++;
        document.getElementById('load-text').innerText = `Yuklanmoqda: \${loaded} / \${total}`;
        resolve();
      }, undefined, () => { loaded++; resolve(); });
    })));
    if (i === 0) fitCamera();
  }

  fitCamera();
  document.getElementById('loader').style.display = 'none';
}

window.addEventListener('resize', () => {
  camera.aspect = window.innerWidth / window.innerHeight;
  camera.updateProjectionMatrix();
  renderer.setSize(window.innerWidth, window.innerHeight);
});

function animate() {
  requestAnimationFrame(animate);
  controls.update();
  renderer.render(scene, camera);
}

animate();
initAtlas();
</script>
</body>
</html>
''';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF14181F),
      appBar: AppBar(
        backgroundColor: const Color(0xFF14181F),
        foregroundColor: Colors.white,
        title: const Text('3D Anatomik Atlas'),
      ),
      body: WebViewWidget(controller: _controller),
    );
  }
}
