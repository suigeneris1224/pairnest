<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Support\Facades\Storage;

class Goal extends Model
{
    protected $fillable = ['name', 'subtitle', 'icon', 'target_amount', 'target_date'];

    protected $hidden = ['photo_path', 'photo_updated_at'];

    /** photo_version changes whenever the cover photo does; null without one. */
    protected $appends = ['cancelled', 'photo_version'];

    protected static function booted(): void
    {
        static::deleted(fn (Goal $goal) => $goal->photo_path && Storage::disk('local')->delete($goal->photo_path));
    }

    protected function casts(): array
    {
        return ['target_amount' => 'float', 'target_date' => 'date:Y-m-d', 'cancelled_at' => 'datetime', 'photo_updated_at' => 'datetime'];
    }

    /** Cancelled goals stay in history with their savings released. */
    public function getCancelledAttribute(): bool
    {
        return $this->cancelled_at !== null;
    }

    public function getPhotoVersionAttribute(): ?int
    {
        return $this->photo_path ? $this->photo_updated_at?->getTimestampMs() : null;
    }

    public function deletePhoto(): void
    {
        if ($this->photo_path) {
            Storage::disk('local')->delete($this->photo_path);
        }
        $this->forceFill(['photo_path' => null, 'photo_updated_at' => null])->save();
    }

    public function contributions(): HasMany
    {
        return $this->hasMany(GoalContribution::class);
    }
}
