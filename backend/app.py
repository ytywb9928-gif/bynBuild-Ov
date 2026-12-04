import os, uuid, json, shutil
from pathlib import Path
from fastapi import FastAPI, UploadFile, File, Form, HTTPException
from fastapi.middleware.cors import CORSMiddleware

ROOT = Path(os.getenv("PROJECT_STORAGE", "./storage")).resolve()
ROOT.mkdir(parents=True, exist_ok=True)
app = FastAPI(title="AHMED AUTO EDITOR API", version="0.1.0")
app.add_middleware(CORSMiddleware, allow_origins=["*"], allow_methods=["*"], allow_headers=["*"])

@app.get("/health")
def health():
    return {"ok": True, "service": "ahmed-auto-editor-backend"}

@app.post("/v1/projects")
async def create_project(
    reference_video: UploadFile = File(...),
    script: str = Form(...),
    language: str = Form("العربية الفصحى"),
    voice_style: str = Form("رجالي عميق"),
    format: str = Form("عمودي 9:16"),
    fps: str = Form("30 FPS"),
    no_music: bool = Form(True),
    approve_paid_generation: bool = Form(False),
):
    if not script.strip():
        raise HTTPException(400, "script is required")
    if not reference_video.filename or not reference_video.filename.lower().endswith((".mp4", ".mov", ".m4v", ".webm")):
        raise HTTPException(415, "Please upload a supported video file")
    project_id = str(uuid.uuid4())
    folder = ROOT / project_id
    folder.mkdir(parents=True)
    video_path = folder / "reference" / Path(reference_video.filename).name
    video_path.parent.mkdir()
    with video_path.open("wb") as out:
        shutil.copyfileobj(reference_video.file, out)
    manifest = {
        "project_id": project_id, "status": "queued_for_configuration",
        "script": script, "language": language, "voice_style": voice_style,
        "format": format, "fps": fps, "no_music": no_music,
        "approve_paid_generation": approve_paid_generation,
        "reference_file": str(video_path.relative_to(folder)),
        "pipeline": [
            {"step": "reference_analysis", "status": "requires_video_analysis_worker"},
            {"step": "voice_generation", "status": "requires_voice_provider"},
            {"step": "asset_research_and_generation", "status": "requires_asset_providers"},
            {"step": "scene_motion_and_editing", "status": "requires_video_generation_worker"},
            {"step": "ffmpeg_render", "status": "requires_ffmpeg_worker"}
        ],
        "note": "Project intake is implemented. Connect provider workers and configure server-side API keys to render a final MP4."
    }
    (folder / "project.json").write_text(json.dumps(manifest, ensure_ascii=False, indent=2), encoding="utf-8")
    return {"project_id": project_id, "status": manifest["status"],
            "message": "تم استلام الفيديو والنص وإنشاء المشروع. يحتاج محرك التحليل والتوليد إلى إعداد مزودي الخدمات على الخادم."}

@app.get("/v1/projects/{project_id}")
def get_project(project_id: str):
    path = ROOT / project_id / "project.json"
    if not path.exists(): raise HTTPException(404, "Project not found")
    return json.loads(path.read_text(encoding="utf-8"))
