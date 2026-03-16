<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Album;
use App\Models\Photo;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;
use Intervention\Image\Laravel\Facades\Image;
use ZipArchive;

class PhotoController extends Controller
{
    public function bulkUpload(Request $request, int $albumId): JsonResponse
    {
        $request->validate([
            'photos' => 'required|array|min:1',
            'photos.*' => 'required|image|max:20480',
        ]);

        $photographer = $request->user()->photographer;
        $album = Album::where('photographer_id', $photographer->id)->findOrFail($albumId);

        $uploaded = [];

        foreach ($request->file('photos') as $file) {
            $uid = uniqid();

            // Process original (compress to 1920px, JPEG 80%)
            $original = Image::read($file);
            $original->scaleDown(width: 1920);
            $originalPath = "clients/{$album->id}/originals/{$uid}.jpg";
            Storage::disk('s3')->put($originalPath, $original->toJpeg(80));

            // Generate 400x400 thumbnail
            $thumb = Image::read($file);
            $thumb->cover(400, 400);
            $thumbPath = "clients/{$album->id}/thumbnails/{$uid}.jpg";
            Storage::disk('s3')->put($thumbPath, $thumb->toJpeg(80));

            $photo = Photo::create([
                'album_id' => $album->id,
                'original_path' => $originalPath,
                'thumbnail_path' => $thumbPath,
                'file_size' => $file->getSize(),
            ]);

            $uploaded[] = $photo;
        }

        return response()->json($uploaded, 201);
    }

    public function destroy(Request $request, int $id): JsonResponse
    {
        $photographer = $request->user()->photographer;

        $photo = Photo::whereHas('album', function ($q) use ($photographer) {
            $q->where('photographer_id', $photographer->id);
        })->findOrFail($id);

        Storage::disk('s3')->delete([$photo->original_path, $photo->thumbnail_path]);
        $photo->delete();

        return response()->json(['message' => 'Photo deleted.']);
    }

    public function download(Request $request, int $albumId)
    {
        $photographer = $request->user()->photographer;
        $album = Album::where('photographer_id', $photographer->id)
            ->with('photos')
            ->findOrFail($albumId);

        $tmpDir = storage_path('app/tmp');
        if (! is_dir($tmpDir)) {
            mkdir($tmpDir, 0755, true);
        }

        $zipPath = "{$tmpDir}/album_{$album->id}_" . time() . '.zip';
        $zip = new ZipArchive();
        $zip->open($zipPath, ZipArchive::CREATE);

        foreach ($album->photos as $photo) {
            $content = Storage::disk('s3')->get($photo->original_path);
            if ($content) {
                $zip->addFromString(basename($photo->original_path), $content);
            }
        }

        $zip->close();

        $safeEventName = preg_replace('/[^A-Za-z0-9_\-]/', '_', $album->event_name);

        return response()->download($zipPath, "{$safeEventName}.zip")
            ->deleteFileAfterSend(true);
    }
}
