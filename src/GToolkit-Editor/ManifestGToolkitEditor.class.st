"
I implement a text editor element that uses an exteral library.
"
Class {
	#name : 'ManifestGToolkitEditor',
	#superclass : 'PackageManifest',
	#category : 'GToolkit-Editor-Manifest',
	#package : 'GToolkit-Editor',
	#tag : 'Manifest'
}

{ #category : 'dependencies' }
ManifestGToolkitEditor class >> mustOnlyDependOn [
	^ {
		'Announcements-Core'.
		'Beacon-Loggers'.
		'Beacon-Signals'.
		'Bloc'.
		'Bloc-Compositor'.
		'Bloc-Layout'.
		'Bloc-Scripter'.
		'Bloc-Text'.
		'Bloc-Text-Rope'.
		'BlocPac-PullAndSlide'.
		'Brick'.
		'Brick-Core'.
		'Brick-Editor'.
		'Brick-Theme'.
		'Collections-Native'.
		'Collections-Sequenceable'.
		'Collections-Strings'.
		'Collections-Support'.
		'Collections-Unordered'.
		'Collections-Weak'.
		'Colors'.
		'FFI-Kernel'.
		'Futures'.
		'GToolkit-Boxer'.
		'GToolkit-Completer'.
		'GToolkit-Examples'.
		'GToolkit-Phlow'.
		'GToolkit-Phlow-Rust'.
		'Kernel'.
		'Multilingual-Encodings'.
		'System-Platforms'.
		'System-SessionManager'.
		'System-Time'.
		'Transcript-NonInteractive'.
		'UnifiedFFI'.
		'Winit'.
		'Zinc-Character-Encoding-Core'.
	}
]

{ #category : 'testing' }
ManifestGToolkitEditor class >> shouldValidateBaseline [
	^ true
]
