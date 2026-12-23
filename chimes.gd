extends Node

const NAMES := ["swing","heavy_swing","hit","thud","slam","boom","hurt","pop","coin","pickup","level","ready","burst","menu","deny","dodge","clear","star"]
var progress
var tones := {}
var clips := {}
var played := {}
var decks := []
var deck := 0
var track := ""
var levels := [0.0,0.0]
var duck := 1.0

func _ready():
	for id in NAMES:
		clips[id] = load("res://audio/%s.wav" % id)
	for i in 2:
		var player := AudioStreamPlayer.new()
		add_child(player)
		decks.append(player)

func play(id: String):
	var now := Time.get_ticks_msec()
	if now - played.get(id,-100) < 35:
		return
	played[id] = now
	voice(clips[id],randf_range(0.94,1.06) if id in ["swing","heavy_swing","hit","thud","slam","coin","pop"] else 1.0)

func voice(stream: AudioStream, pitch := 1.0):
	if progress.effects == 0:
		return
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.pitch_scale = pitch
	player.volume_db = linear_to_db(progress.effects/10.0)
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()

# Called every tick; crossfades whenever the requested track changes.
func music(next: String, quiet: bool):
	if next != track:
		track = next
		deck = 1 - deck
		levels[deck] = 0.0
		decks[deck].stop()
		if next != "":
			var stream: AudioStreamOggVorbis = load("res://audio/%s.ogg" % next)
			stream.loop = true
			decks[deck].stream = stream
			decks[deck].play()
	duck = move_toward(duck,0.35 if quiet else 1.0,0.05)
	for i in 2:
		levels[i] = move_toward(levels[i],1.0 if i == deck else 0.0,0.025)
		decks[i].volume_db = linear_to_db(maxf(0.0001,levels[i]*duck*progress.music/10.0*0.7))
		if i != deck and levels[i] == 0 and decks[i].playing:
			decks[i].stop()

func play_note(hz: int):
	if not tones.has(hz):
		var clip := AudioStreamWAV.new()
		clip.format = AudioStreamWAV.FORMAT_16_BITS
		clip.mix_rate = 22050
		var bytes := PackedByteArray()
		bytes.resize(22050)
		for i in 11025:
			var t := i / 22050.0
			var phase := TAU * hz * t
			var wave := sin(phase) + 0.35 * sin(phase * 2.01) + 0.17 * sin(phase * 3.99)
			bytes.encode_s16(i * 2, int(7000 * wave * exp(-10 * t) * minf(1,t * 300)))
		clip.data = bytes
		tones[hz] = clip
	voice(tones[hz])
