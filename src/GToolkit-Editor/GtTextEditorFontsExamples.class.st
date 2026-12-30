"
I exemplify that the fonts {{gtClass:GtTextEditorFonts}} installs are genuinely used when a Rust editor lays text out.

## Why the obvious check would prove nothing

Asking a Rust editor to use `'Source Code Pro'` and observing that it renders *something* is not evidence. Skia answers every family name with some typeface: an unknown family falls back to a system font, and once any custom font is registered an unknown family falls back to one of those instead. A test that merely sets a family and sees text would pass just as happily with the registry empty.

## What I assert instead

I compare two bundled families that have different metrics, and I use a property that no fallback can accidentally satisfy.

- *Source Code Pro* is monospace. Two strings of the same length, one of narrow glyphs and one of wide ones, must wrap identically and so must measure to the same height. That is true only if a real monospace font was used; the system fallback is proportional.
- *Source Sans Pro* is proportional, so the very same two strings must measure to clearly different heights.

Together these say that the alias resolved to the intended font, and that the two aliases did not collapse onto one fallback.

## How the measuring works

Height is the only layout measurement a {{gtClass:GtTextEditorHandle}} exposes to Smalltalk, so I measure at a fixed width and read how far the text wrapped. Measuring is asynchronous - the command travels to the editor thread - so I poll briefly for the result rather than reading it straight away.
"
Class {
	#name : 'GtTextEditorFontsExamples',
	#superclass : 'Object',
	#category : 'GToolkit-Editor-Library',
	#package : 'GToolkit-Editor',
	#tag : 'Library'
}

{ #category : 'examples' }
GtTextEditorFontsExamples >> changingDefaultFontSizeUpdatesLayout [
	<gtExample>
	<return: #GtTextEditorElement>
	| anEditor aContainer aSpace aPreviousHeight |
	anEditor := GtTextEditorElement new
			defaultFont: BlTheme default editor defaultCodeFont;
			text: 'hello world' asRopedText;
			vFitContent;
			hMatchParent;
			yourself.
	aContainer := BlElement new
			size: 400 @ 300;
			addChild: anEditor;
			yourself.
	aSpace := BlSpace new.
	aSpace root addChild: aContainer.
	10
		timesRepeat: [ aSpace
				requestNextPulse;
				processPulse.
			20 milliSeconds wait ].
	aPreviousHeight := anEditor measuredExtent y.
	anEditor defaultFontSize: 40.
	10
		timesRepeat: [ aSpace processPulse.
			20 milliSeconds wait ].
	self assert: anEditor measuredExtent y > aPreviousHeight.
	^ anEditor
]

{ #category : 'accessing - parameters' }
GtTextEditorFontsExamples >> characterCount [
	^ 200
]

{ #category : 'examples' }
GtTextEditorFontsExamples >> defaultFontTextConvertsForRustEditor [
	<gtExample>
	<return: #BlText>
	| aFont aText |
	aFont := BlFont new
			familyName: 'Source Code Pro';
			fontSize: 24;
			yourself.
	aText := 'Font size' asRopedText.
	aText defaultFont: (BlThemeableFont font: aFont).
	(aText from: 6 to: 9)
		fontName: 'Source Sans Pro';
		fontSize: 17.
	aText
		asGtTextEditorText: GtTextEditorAttributesRegistry new
		forTheme: BlTheme default
		during: [ :anExternalText | self assert: anExternalText asString equals: aText asString ].
	^ aText
]

{ #category : 'examples' }
GtTextEditorFontsExamples >> editorInListWithInheritedFontSizeSettles [
	<gtExample>
	<return: #BrSimpleList>
	| anEditor aList aSpace aLog |
	aList := BrSimpleList new.
	aList
		itemStencil: [ anEditor := GtTextEditorElement new
					defaultFont: BlTheme default editor defaultCodeFont;
					text: 'hello world' asRopedText;
					vFitContent;
					hMatchParent;
					yourself ].
	aList items: #(1).
	aList size: 400 @ 300.
	aSpace := BlSpace new.
	aSpace fontSizeScale: 1.
	aSpace root addChild: aList.
	10
		timesRepeat: [ aSpace
				requestNextPulse;
				processPulse.
			20 milliSeconds wait ].
	self assert: anEditor measuredExtent y > 0.
	aLog := MemoryLogger new.
	aLog
		runFor: GtTextEditorRequestLayoutSignal
		during: [ 10
				timesRepeat: [ aSpace processPulse.
					20 milliSeconds wait ] ].
	self assert: aLog recordings size equals: 0.
	^ aList
]

{ #category : 'accessing - parameters' }
GtTextEditorFontsExamples >> fontSize [
	^ 20
]

{ #category : 'examples' }
GtTextEditorFontsExamples >> fontsAreInstalled [
	"Installing is idempotent, so running me is safe even though the fonts were already
	installed at image startup."
	<gtExample>
	<return: #Array>
	| specifications |
	GtTextEditorFonts installFonts.
	specifications := BrGlamorousFonts fontSpecifications.
	self assert: specifications notEmpty.
	self
		assert: (specifications anySatisfy: [ :each | each familyName = 'Source Code Pro' ]).
	self
		assert: (specifications anySatisfy: [ :each | each familyName = 'Source Sans Pro' ]).
	^ specifications
]

{ #category : 'private - measuring' }
GtTextEditorFontsExamples >> measuredHeightForFamily: aFamilyName text: aString [
	"Lay aString out in a Rust editor with aFamilyName as the default font family and answer the
	resulting height.

	Height is the only layout measurement the handle exposes to Smalltalk, so it stands in for
	glyph width: at a fixed width, wider glyphs wrap sooner and produce a taller result.

	Measuring is asynchronous - the command is handed to the editor thread - so the height is not
	available the instant the request returns. Poll briefly rather than reading immediately,
	and fail loudly if nothing ever arrives, because a height of zero would otherwise look like
	a legitimate measurement and make every comparison below vacuously true."
	| element handle polls height |
	element := GtTextEditorElement new.
	element text: aString asRopedText.
	handle := element privateEditorHandle.
	handle defaultFontSize: self fontSize.
	handle defaultFontName: aFamilyName.
	handle measureWidth: self measurementWidth top: nil height: nil.
	polls := 0.
	height := handle height.
	[ height = 0.0 and: [ polls < 200 ] ] whileTrue: [
		(Delay forMilliseconds: 10) wait.
		polls := polls + 1.
		height := handle height ].
	self
		assert: height > 0.0
		description: [ 'Measuring never completed for ' , aFamilyName printString ].
	^ height
]

{ #category : 'accessing - parameters' }
GtTextEditorFontsExamples >> measurementWidth [
	"The width every measurement is taken at. Narrow enough that 200 characters wrap many
	times, so a difference in glyph width shows up as a clear difference in height."
	^ 200.0
]

{ #category : 'accessing - parameters' }
GtTextEditorFontsExamples >> narrowText [
	"A run of the narrowest common glyph."
	^ String new: self characterCount withAll: $i
]

{ #category : 'support' }
GtTextEditorFontsExamples >> selectionStateOf: anEditor [
	| aSelection polls |
	anEditor
		selectedStringAndIntervalDo: [ :aString :anInterval :aSize :aDocumentId | 
			aSelection := {aString.
					anInterval.
					aDocumentId} ]
		orCursorPositionDo: [ :aPosition | aSelection := {aPosition} ].
	polls := 0.
	[ aSelection isNil and: [ polls < 200 ] ]
		whileTrue: [ anEditor pollEditorMessages.
			(Delay forMilliseconds: 10) wait.
			polls := polls + 1 ].
	self
		assert: aSelection notNil
		description: [ 'Reading the editor selection did not complete' ].
	^ aSelection
]

{ #category : 'examples' }
GtTextEditorFontsExamples >> sourceCodeProIsMonospace [
	"The decisive example: Source Code Pro is a monospace font, so equally long runs of a narrow
	and a wide glyph must wrap identically and measure to the same height.

	No fallback can satisfy this by accident. If the family did not resolve to the bundled font,
	the text would be laid out with a proportional system font and the two heights would differ,
	as sourceSansProIsProportional demonstrates with the very same strings."
	<gtExample>
	<return: #Array>
	| narrowHeight wideHeight |
	self fontsAreInstalled.
	narrowHeight := self
		measuredHeightForFamily: 'Source Code Pro'
		text: self narrowText.
	wideHeight := self measuredHeightForFamily: 'Source Code Pro' text: self wideText.
	self
		assert: narrowHeight = wideHeight
		description: [ 'Source Code Pro must be monospace, so narrow and wide glyphs must wrap '
			, 'identically. Got ' , narrowHeight printString , ' and ' , wideHeight printString
			, ', which means text was laid out with some other, proportional font.' ].
	^ { narrowHeight. wideHeight }
]

{ #category : 'examples' }
GtTextEditorFontsExamples >> sourceSansProIsProportional [
	"The counterpart: Source Sans Pro is proportional, so the same two strings must measure to
	clearly different heights.

	This is what rules out the possibility that both families quietly resolved to one and the
	same fallback font - in that case this example and sourceCodeProIsMonospace could not both
	pass, since they measure identical strings."
	<gtExample>
	<return: #Array>
	| narrowHeight wideHeight |
	self fontsAreInstalled.
	narrowHeight := self
		measuredHeightForFamily: 'Source Sans Pro'
		text: self narrowText.
	wideHeight := self measuredHeightForFamily: 'Source Sans Pro' text: self wideText.
	self
		assert: wideHeight > narrowHeight
		description: [ 'Source Sans Pro must be proportional, so a run of wide glyphs must wrap '
			, 'sooner than a run of narrow ones. Got ' , narrowHeight printString , ' and '
			, wideHeight printString ].
	^ { narrowHeight. wideHeight }
]

{ #category : 'examples' }
GtTextEditorFontsExamples >> theTwoBundledFamiliesLayOutDifferently [
	"The same text measured under both bundled families must give different results.

	If the registry were empty, both family names would be unknown, both would fall back to the
	same font, and these two heights would be equal."
	<gtExample>
	<return: #Array>
	| codeHeight sansHeight |
	self fontsAreInstalled.
	codeHeight := self measuredHeightForFamily: 'Source Code Pro' text: self wideText.
	sansHeight := self measuredHeightForFamily: 'Source Sans Pro' text: self wideText.
	self
		assert: codeHeight ~= sansHeight
		description: [ 'The two bundled families must lay the same text out differently. Both '
			, 'measured ' , codeHeight printString
			, ', which is what would happen if neither family resolved and both fell back to the '
			, 'same font.' ].
	^ { codeHeight. sansHeight }
]

{ #category : 'examples' }
GtTextEditorFontsExamples >> themeChangePreservesTheNativeSelection [
	<gtExample>
	<return: #GtTextEditorElement>
	| aLightTheme aDarkTheme anEditor aHandle aSelection aSmallHeight |
	aLightTheme := BrGlamorousLightTheme new.
	aDarkTheme := BrGlamorousDarkTheme new.
	aDarkTheme editor
		defaultCodeFont: (BlFont new
				familyName: 'Source Code Pro';
				fontSize: 32;
				yourself).
	anEditor := GtTextEditorElement new
			theme: aLightTheme;
			defaultFont: aLightTheme editor defaultCodeFont;
			text: self wideText asRopedText;
			yourself.
	anEditor selectAll.
	aSelection := self selectionStateOf: anEditor.
	self assert: aSelection size equals: 3.
	self assert: aSelection first equals: self wideText.
	aHandle := anEditor privateEditorHandle.
	aHandle
		measureWidth: self measurementWidth
		top: nil
		height: nil.
	aSmallHeight := self
			waitForHeightOf: aHandle
			satisfying: [ :aHeight | aHeight > 0.0 ].
	anEditor theme: aDarkTheme.
	aHandle
		measureWidth: self measurementWidth
		top: nil
		height: nil.
	self waitForHeightOf: aHandle satisfying: [ :aHeight | aHeight > aSmallHeight ].
	self assert: (self selectionStateOf: anEditor) equals: aSelection.
	self assert: anEditor unstyledText asRopedText asString equals: self wideText.
	^ anEditor
]

{ #category : 'support' }
GtTextEditorFontsExamples >> waitForHeightOf: aHandle satisfying: aCondition [
	| aHeight polls |
	aHeight := aHandle height.
	polls := 0.
	[ (aCondition value: aHeight) not and: [ polls < 200 ] ]
		whileTrue: [ (Delay forMilliseconds: 10) wait.
			polls := polls + 1.
			aHeight := aHandle height ].
	self
		assert: (aCondition value: aHeight)
		description: [ 'The editor did not reach the expected height' ].
	^ aHeight
]

{ #category : 'accessing - parameters' }
GtTextEditorFontsExamples >> wideText [
	"A run of the widest common glyph, the same length as narrowText."
	^ String new: self characterCount withAll: $M
]
