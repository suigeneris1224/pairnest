<?php

namespace App\Http\Controllers;

use App\Services\Photo;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use Symfony\Component\HttpFoundation\Response;

/**
 * A goal's cover photo, private to the couple. Uploads are cropped to a
 * 2:1 banner and re-encoded, which drops EXIF data such as GPS location.
 */
class GoalPhotoController extends Controller
{
    private const WIDTH = 1000;

    private const HEIGHT = 500;

    private const DIR = 'goal-photos';

    public function store(Request $request, int $id): JsonResponse
    {
        $goal = $request->user()->couple->goals()->findOrFail($id);
        $request->validate(['photo' => Photo::RULES]);
        $jpeg = Photo::jpeg($request->file('photo'), self::WIDTH, self::HEIGHT);
        $path = self::DIR.'/'.Str::random(40).'.jpg';
        Storage::disk('local')->put($path, $jpeg);

        $old = $goal->photo_path;
        $goal->forceFill(['photo_path' => $path, 'photo_updated_at' => now()])->save();
        if ($old) {
            Storage::disk('local')->delete($old);
        }

        return response()->json(['photo_version' => $goal->photo_version]);
    }

    public function destroy(Request $request, int $id): JsonResponse
    {
        $goal = $request->user()->couple->goals()->findOrFail($id);
        $goal->deletePhoto();

        return response()->json(['photo_version' => null]);
    }

    public function show(Request $request, int $id): Response
    {
        $goal = $request->user()->couple->goals()->findOrFail($id);
        if (! $goal->photo_path || ! Storage::disk('local')->exists($goal->photo_path)) {
            abort(404);
        }

        return response(Storage::disk('local')->get($goal->photo_path), 200, [
            'Content-Type' => 'image/jpeg',
            'Cache-Control' => 'private, max-age=86400',
        ]);
    }
}
