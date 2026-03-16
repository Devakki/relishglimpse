<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Photographer;
use App\Models\PortfolioPhoto;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;
use Intervention\Image\Laravel\Facades\Image;

class PhotographerController extends Controller
{
    /**
     * Public profile — accessible without auth.
     * Includes user name, bio, contact, social links, and portfolio photos with signed URLs.
     */
    public function show(int $id): JsonResponse
    {
        $photographer = Photographer::with('user', 'portfolioPhotos')->findOrFail($id);

        // Attach signed photo URLs for portfolio
        $photographer->portfolioPhotos->transform(function ($p) {
            $p->photo_url = Storage::disk('s3')->temporaryUrl($p->photo_path, now()->addHours(12));
            return $p;
        });

        // Attach signed profile photo URL
        if ($photographer->profile_photo) {
            $photographer->profile_photo_url = Storage::disk('s3')
                ->temporaryUrl($photographer->profile_photo, now()->addHours(12));
        }

        return response()->json($photographer);
    }

    /**
     * Public: return photographer info attached to a specific album/share_token.
     * Used by clients after accessing a gallery to view photographer's portfolio.
     */
    public function showByToken(string $token): JsonResponse
    {
        $album = \App\Models\Album::where('share_token', $token)
            ->with('photographer.user', 'photographer.portfolioPhotos')
            ->firstOrFail();

        $photographer = $album->photographer;

        $photographer->portfolioPhotos->transform(function ($p) {
            $p->photo_url = Storage::disk('s3')->temporaryUrl($p->photo_path, now()->addHours(12));
            return $p;
        });

        if ($photographer->profile_photo) {
            $photographer->profile_photo_url = Storage::disk('s3')
                ->temporaryUrl($photographer->profile_photo, now()->addHours(12));
        }

        return response()->json($photographer);
    }

    public function updateProfile(Request $request): JsonResponse
    {
        $data = $request->validate([
            'bio' => 'nullable|string',
            'phone' => 'nullable|string|max:50',
            'website' => 'nullable|url',
            'instagram' => 'nullable|string|max:100',
            'facebook' => 'nullable|string|max:100',
            'twitter' => 'nullable|string|max:100',
            'services' => 'nullable|array',
        ]);

        $photographer = $request->user()->photographer;
        $photographer->update($data);

        return response()->json($photographer->fresh());
    }

    public function uploadProfilePhoto(Request $request): JsonResponse
    {
        $request->validate(['photo' => 'required|image|max:10240']);

        $photographer = $request->user()->photographer;

        if ($photographer->profile_photo) {
            Storage::disk('s3')->delete($photographer->profile_photo);
        }

        $image = Image::read($request->file('photo'));
        $image->scaleDown(width: 500, height: 500);

        $filename = 'photographers/' . $photographer->id . '/profile/' . uniqid() . '.jpg';
        Storage::disk('s3')->put($filename, $image->toJpeg(80));

        $photographer->update(['profile_photo' => $filename]);

        return response()->json(['profile_photo' => $filename]);
    }

    public function uploadPortfolioPhoto(Request $request): JsonResponse
    {
        $request->validate([
            'photo' => 'required|image|max:20480',
            'category' => 'nullable|string|max:100',
            'is_featured' => 'nullable|boolean',
        ]);

        $photographer = $request->user()->photographer;

        $image = Image::read($request->file('photo'));
        $image->scaleDown(width: 1920);

        $filename = 'photographers/' . $photographer->id . '/portfolio/' . uniqid() . '.jpg';
        Storage::disk('s3')->put($filename, $image->toJpeg(80));

        $portfolioPhoto = PortfolioPhoto::create([
            'photographer_id' => $photographer->id,
            'category' => $request->input('category'),
            'photo_path' => $filename,
            'is_featured' => $request->boolean('is_featured'),
        ]);

        return response()->json($portfolioPhoto, 201);
    }

    public function deletePortfolioPhoto(Request $request, int $id): JsonResponse
    {
        $photographer = $request->user()->photographer;
        $portfolioPhoto = PortfolioPhoto::where('photographer_id', $photographer->id)
            ->findOrFail($id);

        Storage::disk('s3')->delete($portfolioPhoto->photo_path);
        $portfolioPhoto->delete();

        return response()->json(['message' => 'Portfolio photo deleted.']);
    }
}
