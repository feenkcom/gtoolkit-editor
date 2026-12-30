Class {
	#name : 'GtTextEditorElement',
	#superclass : 'BlElement',
	#traits : 'TBrLayoutResizable',
	#classTraits : 'TBrLayoutResizable classTrait',
	#instVars : [
		'viewportTop',
		'viewportHeight',
		'editorProcess',
		'messagesQueue',
		'messagesQueueUpdater',
		'adornments',
		'stylerStrategy',
		'styler',
		'currentStyledText',
		'completionStrategy',
		'completionAttributeTag',
		'completionElement',
		'completionFuture',
		'userModel',
		'history',
		'editorHandle',
		'heightSpec',
		'editorHeight',
		'pendingActions',
		'ropeSnapshot',
		'shouldReplicate',
		'shortcuts',
		'attributesRegistry',
		'editorId'
	],
	#classVars : [
		'UniqueActionIdGenerator'
	],
	#category : 'GToolkit-Editor-UI',
	#package : 'GToolkit-Editor',
	#tag : 'UI'
}

{ #category : 'class initialization' }
GtTextEditorElement class >> initialize [
	UniqueActionIdGenerator := BlUniqueIdGenerator new.
]

{ #category : 'event handling' }
GtTextEditorElement >> addAdornmentElementsWithTags: visibleTags [
	visibleTags do: [ :eachTag |
		adornments
			at: eachTag
			ifPresent: [ :anAssociation |
				anAssociation value ifNotNil: [ :theAdornmentElements |
					self addChildren: theAdornmentElements ] ] ]
]

{ #category : 'api - attributes' }
GtTextEditorElement >> addAppendingAttribute: anAppendingAttribute atAppendingAttribute: anotherAppendingAttribute [
	<return: #Number>
	| attributeTag |
	attributeTag := 0.
	self
		assert: [ anAppendingAttribute isKindOf: BlTextAttribute ]
		description: [ 'anAppendingAttribute must be a text attribute: {1}'
				format: {anAppendingAttribute} ].

	self
		assert: [ anAppendingAttribute isAdornment and: [ anAppendingAttribute shouldAppend ] ]
		description: [ 'anAppendingAttribute must be an appending text attribute: {1}'
				format: {anAppendingAttribute} ].

	self
		assert: [ anotherAppendingAttribute isKindOf: BlTextAttribute ]
		description: [ 'anotherAppendingAttribute must be a text attribute: {1}'
				format: {anotherAppendingAttribute} ].

	self
		assert: [ anotherAppendingAttribute isAdornment
				and: [ anotherAppendingAttribute shouldAppend ] ]
		description: [ 'anotherAppendingAttribute must be an appending text attribute: {1}'
				format: {anotherAppendingAttribute} ].
				
	attributesRegistry
		findAttributeTag: anotherAppendingAttribute
		ifFound: [ :rustAppendingTag | 
			anAppendingAttribute
				gtEditorAsExternalTextAttribute: attributesRegistry
				forTheme: self theme
				during: [ :rustAttribute | 
					attributeTag := editorHandle
							addAppendingAttribute: rustAttribute
							atAppendingAttributeTag: rustAppendingTag ] ].

	^ attributeTag
]

{ #category : 'api - attributes' }
GtTextEditorElement >> addAttribute: anAttribute overMarker: aMarkerAttribute [
	<return: #Number>
	| attributeTag |
	attributeTag := 0.

	self
		assert: [ aMarkerAttribute isKindOf: BrTextInvisibleMarkerAttribute ]
		description: [ 'aMarkerAttribute must be a marker attribute: {1}' format: {aMarkerAttribute} ].

	attributesRegistry
		findAttributeTag: aMarkerAttribute
		ifFound: [ :rustMarkerTag | 
			anAttribute
				gtEditorAsExternalTextAttribute: attributesRegistry
				forTheme: self theme
				during: [ :rustAttribute | 
					attributeTag := editorHandle
							addAttribute: rustAttribute
							overMarkerTag: rustMarkerTag ] ].

	GtTextEditorAddAttributeOverMarkerSignal new
		attribute: anAttribute;
		markerAttribute: aMarkerAttribute;
		attributeTag: attributeTag;
		emit.

	^ attributeTag
]

{ #category : 'api - attributes' }
GtTextEditorElement >> addAttribute: anAttribute overRange: aGtTextEditorRange [
	<return: #Number>
	| attributeTag |
	attributeTag := 0.

	anAttribute
		gtEditorAsExternalTextAttribute: attributesRegistry
		forTheme: self theme
		during: [ :externalAttribute | 
			attributeTag := editorHandle
					addAttribute: externalAttribute
					overRange: aGtTextEditorRange ].

	GtTextEditorAddAttributeOverRangeSignal new
		attribute: anAttribute;
		attributeTag: attributeTag;
		range: aGtTextEditorRange;
		emit.

	^ attributeTag
]

{ #category : 'api - navigation' }
GtTextEditorElement >> addCursorAtVisualPoint: aPoint [
	
	editorHandle addCursorAtVisualPoint: aPoint
]

{ #category : 'api - shortcuts' }
GtTextEditorElement >> addEditorShortcut: aBrTextEditorShortcut [
	shortcuts
		add: aBrTextEditorShortcut
		ifAdded: [ :aNewEditorShortcut | self onShortcutAdded: aNewEditorShortcut ]
		ifReplaced: [ :aPreviousEditorShortcut | self onShortcutRemoved: aPreviousEditorShortcut ]
]

{ #category : 'adding' }
GtTextEditorElement >> addEditorShortcuts: aCollectionOfShortcuts [
	aCollectionOfShortcuts
		do: [ :eachShortcut | self addEditorShortcut: eachShortcut ]
]

{ #category : 'api - highlighting' }
GtTextEditorElement >> addHighlight: aBrTextHighlight overMarker: aMarkerAttribute [
	self
		assert: [ aMarkerAttribute isKindOf: BrTextInvisibleMarkerAttribute ]
		description: [ 'aMarkerAttribute must be a marker attribute: {1}' format: {aMarkerAttribute} ].

	aBrTextHighlight
		asGtExternalTextHighlightForTheme: self theme
		during: [ :externalHighlight | 
			attributesRegistry
				findAttributeTag: aMarkerAttribute
				ifFound: [ :rustMarkerTag | editorHandle addHighlight: externalHighlight overMarkerTag: rustMarkerTag ] ]
]

{ #category : 'api - highlighting' }
GtTextEditorElement >> addHighlight: aBrTextHighlight overRange: aGtTextEditorRange [
	aBrTextHighlight
		asGtExternalTextHighlightForTheme: self theme
		during: [ :externalHighlight |
			editorHandle addHighlight: externalHighlight overRange: aGtTextEditorRange ]
]

{ #category : 'private' }
GtTextEditorElement >> applyDefaultFont: aFont [
	| aBuilder isNameChanged isSizeChanged |
	aBuilder := BlTextFontAndStyleBuilder new.
	aBuilder defaultFont: (aFont blocResolveFontForTheme: self theme).
	self userData
		at: #textEditorDefaultFontName
		ifPresent: [ :aName | aBuilder defaultFamilyName: aName ].
	self userData
		at: #textEditorDefaultFontSize
		ifPresent: [ :anAttribute | anAttribute applyOnFontAndStyleBuilder: aBuilder ].
	isNameChanged := self sendDefaultFontName: aBuilder resolvedFontFamilyName.
	isSizeChanged := self sendDefaultFontSize: aBuilder resolvedFontSize value.
	(isNameChanged or: [ isSizeChanged ]) ifFalse: [ ^ self ].	"Not needed, as #onEditorLayoutReady: requests a layout when the extent changes.
	https://github.com/feenkcom/gtoolkit-editor/issues/31"	"self requestLayout."
	self invalidate
]

{ #category : 'private' }
GtTextEditorElement >> applyDefaultForeground: aPaint [
	editorHandle defaultForeground: (aPaint blocResolveColorForTheme: self theme).
	self invalidate
]

{ #category : 'api - attributes' }
GtTextEditorElement >> attributesKindOf: anAppendingAttributeClass atRange: aBrTextCharacterRange [
	"Find styled text attributes of kind.
	TODO: maybe we can call it markerWithPurpose:atRange: and limit it to the specific markers."

	self flag: #TODO.

	self
		assert: [ anAppendingAttributeClass inheritsFrom: BlTextAttribute ]
		description: [ 'anAppendingAttributeClass must be a text attribute class: {1}'
				format: {anAppendingAttributeClass} ].

	currentStyledText ifNil: [ ^ #() ].

	^ Array
		streamContents: [ :aStream | 
			(currentStyledText
				from: aBrTextCharacterRange start
				to: aBrTextCharacterRange end) attributesFinder
				findAttributesSuchThat: [ :eachAttribute | eachAttribute isKindOf: anAppendingAttributeClass ]
				indicesDo: [ :eachStart :eachStop :eachAttribute | aStream nextPut: eachAttribute ] ]
]

{ #category : 'api - mode' }
GtTextEditorElement >> beReadOnlyWithSelection [
	
]

{ #category : 'accessing' }
GtTextEditorElement >> completionStrategy [
	^ completionStrategy
]

{ #category : 'accessing' }
GtTextEditorElement >> completionStrategy: aStrategy [
	self assert: [ aStrategy isNotNil ].
	completionStrategy := aStrategy
]

{ #category : 'api - editing' }
GtTextEditorElement >> copySelected [
	editorHandle copySelected
]

{ #category : 'api - editing' }
GtTextEditorElement >> cutSelected [
	editorHandle cutSelected
]

{ #category : 'debug' }
GtTextEditorElement >> debugDocumentId [
	"Do not use in production. Just for testing while developing the text editor"
	
	^ currentStyledText documentId
]

{ #category : 'initialization' }
GtTextEditorElement >> defaultCompletionStrategy [
	^ BrTextEditorCompletionStrategy empty
]

{ #category : 'accessing' }
GtTextEditorElement >> defaultFont: aFont [
	| aFontSnapshot |
	aFontSnapshot := aFont copy.
	self userData at: #textEditorDefaultFont put: aFontSnapshot.
	self applyDefaultFont: aFontSnapshot
]

{ #category : 'accessing' }
GtTextEditorElement >> defaultFontName: aFontFamilyName [
	self userData at: #textEditorDefaultFontName put: aFontFamilyName.
	self sendDefaultFontName: aFontFamilyName
]

{ #category : 'accessing' }
GtTextEditorElement >> defaultFontSize: aFontSize [
	self userData
		at: #textEditorDefaultFontSize
		put: (BlFontSizeDefaultAttribute size: aFontSize).
	self sendDefaultFontSize: aFontSize
]

{ #category : 'accessing' }
GtTextEditorElement >> defaultForeground: aPaint [
	self userData at: #textEditorDefaultForeground put: aPaint.
	self applyDefaultForeground: aPaint
]

{ #category : 'styling' }
GtTextEditorElement >> defaultStylerStrategy [
	^ GtTextEditorStylerAsyncStrategy new
]

{ #category : 'api - editing' }
GtTextEditorElement >> deleteNextAtCursor [
	editorHandle deleteNextAtCursor
]

{ #category : 'api - editing' }
GtTextEditorElement >> deletePreviousAtCursor [
	editorHandle deletePreviousAtCursor
]

{ #category : 'api - selection' }
GtTextEditorElement >> deselectAll [
	editorHandle deselectAll
]

{ #category : 'accessing' }
GtTextEditorElement >> doNotReplicate [
	shouldReplicate := false
]

{ #category : 'accessing' }
GtTextEditorElement >> editor [
	self flag: #TODO.

	^ self
]

{ #category : 'private' }
GtTextEditorElement >> ensureEditorProcess [
	editorProcess registerEditor: self
]

{ #category : 'api - attributes' }
GtTextEditorElement >> executeAdornmentActionOfAdornmentAttribute: anAdornmentAttribute [
	attributesRegistry
		findAttributeTag: anAdornmentAttribute
		ifFound: [ :anAttributeTag | editorHandle executeAdornmentAction: anAttributeTag ]
]

{ #category : 'api - selection' }
GtTextEditorElement >> extendSelectionDown [
	editorHandle extendSelectionDown
]

{ #category : 'api - selection' }
GtTextEditorElement >> extendSelectionLeft [
	editorHandle extendSelectionLeft
]

{ #category : 'api - selection' }
GtTextEditorElement >> extendSelectionRight [
	editorHandle extendSelectionRight
]

{ #category : 'api - selection' }
GtTextEditorElement >> extendSelectionToLineEnd [
	editorHandle extendSelectionToLineEnd
]

{ #category : 'api - selection' }
GtTextEditorElement >> extendSelectionToLineStart [
	editorHandle extendSelectionToLineStart
]

{ #category : 'api - selection' }
GtTextEditorElement >> extendSelectionUp [
	editorHandle extendSelectionUp
]

{ #category : 'accessing' }
GtTextEditorElement >> fontSizeProperty: aProperty [
	self userData
		at: #textEditorDefaultFontSize
		put: aProperty asDefaultFontSizeAttribute.
	self userData
		at: #textEditorDefaultFont
		ifPresent: [ :aFont | self applyDefaultFont: aFont ]
		ifAbsent: [ self sendDefaultFontSize: aProperty fontSize value ]
]

{ #category : 'gt - extensions' }
GtTextEditorElement >> gtAdornmentsViewFor: aView [
	<gtView>

	^ aView tree
		title: 'Adornments';
		items: [ attributesRegistry tagsAndAttributes ];
		expandUpTo: 1;
		children: [ :anObject | 
			(anObject isKindOf: Association)
				ifTrue: [ adornments
						at: anObject key
						ifPresent: [ :aValue | aValue value asCollection ]
						ifAbsent: [ #() ] ]
				ifFalse: [ #() ] ];
		itemText: [ :anObject | 
			(anObject isKindOf: Association)
				ifTrue: [ 'Tag {1}: {2}'
						format: {anObject key.
								anObject value} ]
				ifFalse: [ 'Element: {1}' format: {anObject} ] ];
		send: [ :anObject | 
			(anObject isKindOf: Association)
				ifTrue: [ anObject value ]
				ifFalse: [ anObject ] ]
]

{ #category : 'gt - extensions' }
GtTextEditorElement >> gtAsPhlowObjectActionFor: anAction [
	<gtAction>
	^ anAction button
		id: #'phlow--inspect-editor-handle';
		priority: 1;
		tooltip: 'Inspect editor handle';
		icon: (self class environment at: #BrGlamorousVectorIcons) rustLogo;
		action: [ :aButton | aButton phlow spawnObject: editorHandle ]
]

{ #category : 'todo' }
GtTextEditorElement >> history [
	"Do we want to this object here? I see #undo and #redo methods."

	self flag: #TODO.
	^ history ifNil: [ history := BrTextEditorHistory new ]
]

{ #category : 'todo' }
GtTextEditorElement >> history: aBrTextEditorHistory [
	"Do we want to this object here? I see #undo and #redo methods."

	self flag: #TODO.
	history := aBrTextEditorHistory
]

{ #category : 'initialization' }
GtTextEditorElement >> initialize [
	| semaphoreIndex |
	super initialize.
	self beFocusable.
	editorProcess := GtTextEditorProcess current.
	semaphoreIndex := editorProcess semaphoreIndex.
	
	shouldReplicate := true.
	
	adornments := OrderedDictionary new.
	attributesRegistry := GtTextEditorAttributesRegistry new.
	
	pendingActions := AsyncSharedDictionary new.
	
	ropeSnapshot := BlCollectionRope collection: ''.

	styler := BlTextNullStyler new.
	stylerStrategy := self defaultStylerStrategy.

	shortcuts := BrTextEditorShortcuts new.
	
	self initializeCompletion.

	editorHandle := GtTextEditorEmbedder
			forSemaphoreIndex: semaphoreIndex
			during: [ :pharoEmbedder | 
				messagesQueue := pharoEmbedder messagesQueue.
				GtTextEditorHandle forEmbedder: pharoEmbedder ].
				
	editorId := GtTextEditorId withId: editorHandle editorId.
	editorHandle tabWidth: 2.
	editorHandle enableSmoothScrolling.

	messagesQueueUpdater := BrElementUpdater new
			element: self;
			action: (MessageSend receiver: self selector: #pollEditorMessages).

	self beInSeparateCompositionLayer.
	
	self when: BlFocusEvent do: [ :anEvent | self onGotFocus: anEvent ].
	self when: BlBlurEvent do: [ :anEvent | self onLostFocus: anEvent ].
	self when: BlMouseWheelEvent do: [ :anEvent | self onMouseWheelEvent: anEvent ].
	self when: BlMouseMoveEvent do: [ :anEvent | self onMouseMoveEvent: anEvent ].
	self when: BlMouseDownEvent do: [ :anEvent | self onMouseDownEvent: anEvent ].
	self when: BlMouseDoublePressEvent do: [ :anEvent | self onMouseDoublePressEvent: anEvent ].
	
	self when: BlMouseUpEvent do: [ :anEvent | self onMouseUpEvent: anEvent ].
	self when: BlClickEvent do: [ :anEvent | self onClickEvent: anEvent ].

	self when: BlDragStartEvent do: [ :anEvent | self onDragStartEvent: anEvent ].

	self when: BlDragEvent do: [ :anEvent | self onDragEvent: anEvent ].

	self when: BlDragEndEvent do: [ :anEvent | self onDragEndEvent: anEvent ].

	self when: BlTextInputEvent do: [ :anEvent | self onTextInputEvent: anEvent ].

	self when: BrTextStyledEvent do: [ :anEvent | self onTextStyledEvent: anEvent ].
	self initializeShortcuts
]

{ #category : 'initialization' }
GtTextEditorElement >> initializeCompletion [
	completionStrategy := self defaultCompletionStrategy.
	completionElement := self newCompletionList.
	completionFuture := self newCompletionFuture.

	self eventDispatcher forwardShortcuts
		targetObject: completionElement;
		// GtTextEditorCompletionListId;
		forwardWhen: [ :aTargetElement | aTargetElement isAddedToSceneGraph ]
]

{ #category : 'initialization' }
GtTextEditorElement >> initializeShortcuts [
	self
		addShortcut: (BlShortcutWithAction new
				combination: BlKeyCombination backspace;
				action: [ self deletePreviousAtCursor ]).

	self
		addShortcut: (BlShortcutWithAction new
				combination: BlKeyCombination delete;
				action: [ self deleteNextAtCursor ]).

	self
		addShortcut: (BlShortcutWithAction new
				combination: BlKeyCombination enter;
				action: [ self insertLineEndingAtCursor ]).

	self
		addShortcut: (BlShortcutWithAction new
				combination: BlKeyCombination tab;
				action: [ self insertTabAtCaretsOrIndent ]).

	self
		addShortcut: (BlShortcutWithAction new
				combination: BlKeyCombination escape;
				action: [ self deselectAll ]).
				
	self
		addShortcut: (BlShortcutWithAction new
				combination: BlKeyCombination pageUp;
				action: [ self privateScrollPageUp ]).
				
	self
		addShortcut: (BlShortcutWithAction new
				combination: BlKeyCombination pageDown;
				action: [ self privateScrollPageDown ]).

	self
		addShortcut: (BlShortcutWithAction new
				combination: BlKeyCombination shiftTab;
				action: [ self unindent ]).

	self
		addShortcut: (BlShortcutWithAction new
				combination: BlKeyCombination arrowLeft;
				action: [ self moveCursorLeft ]).

	self
		addShortcut: (BlShortcutWithAction new
				combination: BlKeyCombination shiftArrowLeft;
				action: [ self extendSelectionLeft ]).

	self
		addShortcut: (BlShortcutWithAction new
				combination: BlKeyCombination shiftArrowRight;
				action: [ self extendSelectionRight ]).

	self
		addShortcut: (BlShortcutWithAction new
				combination: BlKeyCombination shiftArrowUp;
				action: [ self extendSelectionUp ]).

	self
		addShortcut: (BlShortcutWithAction new
				combination: BlKeyCombination shiftArrowDown;
				action: [ self extendSelectionDown ]).

	self
		addShortcut: (BlShortcutWithAction new
				combination: BlKeyCombination primaryA;
				action: [ self selectAll ]).

	self
		addShortcut: (BlShortcutWithAction new
				combination: BlKeyCombination arrowRight;
				action: [ self moveCursorRight ]).

	self
		addShortcut: (BlShortcutWithAction new
				combination: BlKeyCombination arrowUp;
				action: [ self moveCaretsUp ]).

	self
		addShortcut: (BlShortcutWithAction new
				combination: BlKeyCombination arrowDown;
				action: [ self moveCaretsDown ]).

	self
		addShortcut: (BlShortcutWithAction new
				combination: BlKeyCombination primaryC;
				action: [ self copySelected ]).

	self
		addShortcut: (BlShortcutWithAction new
				combination: BlKeyCombination primaryX;
				action: [ self cutSelected ]).

	self
		addShortcut: (BlShortcutWithAction new
				combination: BlKeyCombination primaryV;
				action: [ self pasteAtCarets ]).

	self
		addShortcut: (BlShortcutWithAction new
				combination: BlKeyCombination primaryZ;
				action: [ self undo ]).

	self
		addShortcut: (BlShortcutWithAction new
				combination: BlKeyCombination primaryShiftZ;
				action: [ self redo ]).

	self
		addShortcut: (BlShortcutWithAction new
				combination: BlKeyCombination builder primary home build;
				action: [ self moveCursorToBeginning ]).

	self
		addShortcut: (BlShortcutWithAction new
				combination: BlKeyCombination builder primary end build;
				action: [ self moveCursorToEnd ]).

	self
		addShortcut: (BlShortcutWithAction new
				combination: BlKeyCombination primaryArrowLeft;
				action: [ self moveCursorToLineStart ]).

	self
		addShortcut: (BlShortcutWithAction new
				combination: BlKeyCombination primaryArrowRight;
				action: [ self moveCursorToLineEnd ]).

	self
		addShortcut: (BlShortcutWithAction new
				combination: BlKeyCombination primaryShiftArrowLeft;
				action: [ self extendSelectionToLineStart ]).

	self
		addShortcut: (BlShortcutWithAction new
				combination: BlKeyCombination primaryShiftArrowRight;
				action: [ self extendSelectionToLineEnd ])
]

{ #category : 'api - editing' }
GtTextEditorElement >> insertLineEndingAtCursor [
	editorHandle
		insertNewLine: GtTextEditorLineBreakStyle Auto
		inheritWhitespace: true
]

{ #category : 'api - editing' }
GtTextEditorElement >> insertStringAtCursor: aString [
	editorHandle insertStringAtCursor: aString
]

{ #category : 'api - editing' }
GtTextEditorElement >> insertTabAtCaretsOrIndent [
	editorHandle insertTabOrIndent
]

{ #category : 'layout' }
GtTextEditorElement >> measure: anExtentMeasurementSpec [
	GtTextEditorMeasureSignal new
		measurementSpec: anExtentMeasurementSpec;
		emit.

	^ super measure: anExtentMeasurementSpec.
]

{ #category : 'accessing' }
GtTextEditorElement >> model [
	^ userModel
]

{ #category : 'accessing' }
GtTextEditorElement >> model: anObject [
	"Users can set what ever object they need.
	Currently, we call #model in `GtSourceCoderShortcut>>#performOnEditor:element:dueTo:`,
	which is called from `GtTextualCoder>>#addContextMenuItemFrom:group:withId:to:`.
	Ideally, we would like to remove this need and pass the editor element to the method,
	which would be `GtNewTextualCoderElement`.
	We set it in `GtNewTextualCoderElement>>#onTextualCoderViewModelChanged`."
	
	self flag: #TODO.

	userModel := anObject
]

{ #category : 'api - navigation' }
GtTextEditorElement >> moveCaretsDown [
	editorHandle moveCaretsDown
]

{ #category : 'api - navigation' }
GtTextEditorElement >> moveCaretsUp [
	editorHandle moveCaretsUp
]

{ #category : 'api - navigation' }
GtTextEditorElement >> moveCursorLeft [
	"Moves the cursor one letter at a time to the left from the current position and deselects any selected text."
	
	editorHandle moveCursorLeft
]

{ #category : 'api - navigation' }
GtTextEditorElement >> moveCursorRight [
	"Moves the cursor one letter at a time to the right from the current position and deselects any selected text"
	
	editorHandle moveCursorRight
]

{ #category : 'api - navigation' }
GtTextEditorElement >> moveCursorTo: aCharacterOffset [
	"Moves cursor to a given 0-based character offset (same convention as the position returned by #caretOffset)."

	editorHandle moveCursorTo: aCharacterOffset
]

{ #category : 'api - navigation' }
GtTextEditorElement >> moveCursorToBeginning [
	"Moves the cursor to the beginning of the current editor and deselects any selected text."
	
	editorHandle moveCursorToBeginning
]

{ #category : 'api - navigation' }
GtTextEditorElement >> moveCursorToEnd [
	"Moves the cursor to the end of the current editor and deselects any selected text."
	
	editorHandle moveCursorToEnd
]

{ #category : 'api - navigation' }
GtTextEditorElement >> moveCursorToLineEnd [
	"Moves the cursor to the end of the current line and deselects any selected text."
	
	editorHandle moveCursorToLineEnd
]

{ #category : 'api - navigation' }
GtTextEditorElement >> moveCursorToLineStart [
	"Moves the cursor to the start of the current line and deselects any selected text."
	
	editorHandle moveCursorToLineStart
]

{ #category : 'api - navigation' }
GtTextEditorElement >> moveCursorToVisualPoint: aPoint [	
	editorHandle moveCursorToVisualPoint: aPoint
]

{ #category : 'initialization' }
GtTextEditorElement >> newCompletionFuture [
	^ (BrAsyncElementFuture on: self)
		whenSuccess: [ :thisEditor :aCompletionRequest | 
			completionAttributeTag ifNotNil: [ :aTag |
				self removeAttributeTagged: aTag.
				completionAttributeTag := nil ].
			aCompletionRequest ifNotNil: [ 
				completionElement stream: aCompletionRequest completionStream.
				completionAttributeTag := self
						addAttribute: (GtTextEditorCompletionAttachmentAttribute new completionElement: completionElement)
						overRange: (BrTextByteRange
							start: aCompletionRequest byteOffset
							end: aCompletionRequest byteOffset
							documentId: aCompletionRequest documentId) ] ];
		whenError: [ :thisEditor :anError | completionAttributeTag ifNotNil: [ :aTag | self removeAttributeTagged: aTag ] ];
		whenPending: [ :thisEditor | ];
		yourself
]

{ #category : 'initialization' }
GtTextEditorElement >> newCompletionList [
	^ GtTextEditorCompletionSimpleListElement new
		onComplete: [ :selectedItem | self onCompleteWithSelectedItem: selectedItem ]
]

{ #category : 'hooks - children' }
GtTextEditorElement >> onAddedToSceneGraph [
	| window |
	super onAddedToSceneGraph.

	window := ExternalAddress null.

	self
		spaceDo: [ :aSpace | 
			aSpace
				hostSpaceDo: [ :aHostSpace | 
					window := aHostSpace window ] ].

	editorHandle setRenderThreadWakerThunk: window.

	self ensureEditorProcess.
	self pollEditorMessagesRequest.
]

{ #category : 'event handling' }
GtTextEditorElement >> onClickEvent: anEvent [
	anEvent consumed: true
]

{ #category : 'event handling' }
GtTextEditorElement >> onCompleteWithSelectedItem: selectedItem [
	| completionString |
	(selectedItem isNil or: [ selectedItem isEmpty ]) 
		ifTrue: [ ^ self ].

	completionAttributeTag ifNotNil: [ :aTag | 
		self removeAttributeTagged: aTag.
		completionAttributeTag := nil ].
		
	completionString := selectedItem text asString.
	completionString := completionString copyReplaceAll: ':' with: ': _ '.

	self insertStringAtCursor: completionString.
	
	"We also need to add an attribute to `_` to enable tab key to jump between them."
	self flag: #TODO.
]

{ #category : 'event handling' }
GtTextEditorElement >> onDragEndEvent: anEvent [
	anEvent consumed: true.
	
	editorHandle endSelectionAtVisualPoint
]

{ #category : 'event handling' }
GtTextEditorElement >> onDragEvent: anEvent [
	anEvent consumed: true.
	
	editorHandle updateSelectionAtVisualPoint: anEvent localPosition
]

{ #category : 'event handling' }
GtTextEditorElement >> onDragStartEvent: anEvent [
	anEvent consumed: true.
	
	editorHandle startSelectionAtVisualPoint: anEvent localPosition
]

{ #category : 'event handling' }
GtTextEditorElement >> onEditorActiveCaretMoved: aMessage [
	self dispatchEvent: (BrTextEditorCursorChangedEvent new cursors: (BrTextEditorCursor at: aMessage newCharacterOffset))
]

{ #category : 'event handling' }
GtTextEditorElement >> onEditorAdornmentMeasured: aMessage [
	adornments
		at: aMessage adornmentTag
		ifPresent: [ :anAssociation |
			| anAdornmentAttribute aTextPiece theAdornmentElements |
			
			anAdornmentAttribute := anAssociation key.
			theAdornmentElements := anAssociation value.
			theAdornmentElements ifNil: [
				aTextPiece := GtTextEditorTextPiece new
					initializeWith: (GtTextEditorTextOfAdornment new setEditorElement: self adornmentId: aMessage adornmentTag)
					from: 0
					to: 0
					delimiter: 0.
				
				theAdornmentElements := (anAdornmentAttribute affect: aTextPiece in: self) asOrderedCollection.
				theAdornmentElements do: [ :each |
					each userData at: #editorAdornmentId put:aMessage adornmentTag
				].
				self addChildren: theAdornmentElements.
				anAssociation value: theAdornmentElements
			].
		]
		ifAbsent: [
		
		]
]

{ #category : 'event handling' }
GtTextEditorElement >> onEditorAdornmentsAdded: aMessage [
	"The aMessage adornmentTags message includes adornment tags that are added to a text. Adornments that are referenced by other adornments and repeatedly added to the text are included in #onEditorAdornmentsVisible: messages."

	aMessage adornmentTags
		do: [ :eachTag | 
			attributesRegistry
				findAttribute: eachTag
				ifFound: [ :pharoAttribute | 
					adornments
						at: eachTag
						ifAbsent: [ adornments at: eachTag put: pharoAttribute -> nil ] ] ]
]

{ #category : 'event handling' }
GtTextEditorElement >> onEditorAdornmentsGone: aMessage [
	"The aMessage adornmentTags message includes adornment tags that were removed from a text but are still referenced by other adornments. For example, it happens in case of collapsed expanders. The collapsed adornment is removed from the text, but is still referenced by the expander adornment."

	| goneTags |
	goneTags := aMessage adornmentTags asSet.

	self removeAdornmentElementsWithTags: goneTags
]

{ #category : 'event handling' }
GtTextEditorElement >> onEditorAdornmentsRemoved: aMessage [
	"The aMessage adornmentTags message includes only adornment tags that are not referenced by any other adornment. For cases like collapsed expander, the collapsed adornment is not included in this message. Instead, #onEditorAdornmentsGone: is sent."

	| removedTags |
	"what happens when we  redo/undo? maybe we shouldn't remove it from the bank yet."
	removedTags := aMessage adornmentTags.
	removedTags
		do: [ :eachTag | 
			adornments removeKey: eachTag ifAbsent: [  ].
			self flag: #TODO.
			attributesRegistry unregisterAttributeByTag: eachTag ].

	removedTags := removedTags asSet.
	self removeAdornmentElementsWithTags: removedTags
]

{ #category : 'event handling' }
GtTextEditorElement >> onEditorAdornmentsVisible: aMessage [
	"The aMessage adornmentTags message includes adornmet tags that are referenced by other adornments (e.g., expanders) and are newly added to the text (when expander is expanded)."

	self addAdornmentElementsWithTags: aMessage adornmentTags asSet
]

{ #category : 'event handling' }
GtTextEditorElement >> onEditorCursorReachedBoundary: aMessage [
	| anEvent |
	anEvent := BrTextEditorCursorReachedBoundaryEvent new
		cursor: (BrTextEditorCursor at: aMessage cursorCharacterOffset).
	aMessage isTop
		ifTrue: [ anEvent beTop ]
		ifFalse: [ anEvent beBottom ].
	self dispatchEvent: anEvent
]

{ #category : 'event handling' }
GtTextEditorElement >> onEditorLayoutReady: aMessage [	
	self ignoreRequestLayoutDuring:  [
	
		self children
			do: [ :eachChild | 
				eachChild userData
					at: #editorAdornmentId
					ifPresent: [ :anAdornmentTag | 
						aMessage
							adornmentPosition: anAdornmentTag
							ifPresent: [ :adornmentPosition |
								eachChild relocate: adornmentPosition ]
							ifAbsent: [  ] ] ] ].
	
	GtTextEditorLayoutReadySignal new
		newMeasuredExtent: aMessage editorExtent;
		previousMeasuredExtent: self measuredExtent;
		emit.
	
	(aMessage editorExtent closeTo: self measuredExtent precision: 0.01)
    ifTrue: [ self invalidate ]
    ifFalse: [ self privatePreviousMeasurementSpec: nil.
               self invalidate.
               self requestLayout ]
]

{ #category : 'event handling' }
GtTextEditorElement >> onEditorMeasureAdornment: aMessage [
	adornments
		at: aMessage adornmentTag
		ifPresent: [ :anAssociation |
			| anAdornmentAttribute aTextPiece theAdornmentElements |
			
			anAdornmentAttribute := anAssociation key.
			theAdornmentElements := anAssociation value.
			theAdornmentElements ifNil: [
				aTextPiece := GtTextEditorTextPiece new
					initializeWith: (GtTextEditorTextOfAdornment new setEditorElement: self adornmentId: aMessage adornmentTag)
					from: 0
					to: 0
					delimiter: 0.
				
				theAdornmentElements := (anAdornmentAttribute affect: aTextPiece in: self) asOrderedCollection.
				theAdornmentElements do: [ :each |
					each userData at: #editorAdornmentId put:aMessage adornmentTag
				].
				self addChildren: theAdornmentElements.
				anAssociation value: theAdornmentElements
			].
		]
		ifAbsent: [  ]
]

{ #category : 'event handling' }
GtTextEditorElement >> onEditorPerformAction: aMessage [
	| anAction |
	anAction := pendingActions
		removeKey: aMessage actionId
		ifAbsent: [ ^ self ].

	anAction value: aMessage
]

{ #category : 'event handling' }
GtTextEditorElement >> onEditorScrollEdgeReached: aMessage [
	
]

{ #category : 'private - styling' }
GtTextEditorElement >> onEditorStyledTextRejected: aMessage [
	"The editor discarded a styled text I sent, because the document moved while I was styling.
	Nothing to repair here: the styled text is gone and a newer styling round is what replaces it.
	The signal is what makes the discarded round visible on a timeline."
	GtTextEditorStyledTextRejectedSignal new
		element: self;
		expectedDocumentId: aMessage expectedDocumentId;
		receivedDocumentId: aMessage receivedDocumentId;
		emit
]

{ #category : 'event handling' }
GtTextEditorElement >> onEditorTextChanged: aMessage [
	aMessage modificationReasonsDo: [ :eachReason | eachReason sendTo: self with: aMessage ].

	self dispatchEvent: (BrTextEditorModifiedEvent new documentId: aMessage documentId).
]

{ #category : 'event handling' }
GtTextEditorElement >> onEditorTextCompletionRequest: aMessage [
	| contextBeforeCaret completionPrefix completionResult completionOffset completionRequest hasCompletionsFuture|
	
	contextBeforeCaret := aMessage contextBeforeCaret.
	
	completionPrefix := (completionStrategy
		completionPrefixAt: contextBeforeCaret size
		in: contextBeforeCaret ) ifNil: [ '' ].
		
	completionOffset := (ZnUTF8Encoder default encodeString: completionPrefix) size.
		
	completionResult := completionStrategy
		completionResultFor: contextBeforeCaret
		at: contextBeforeCaret size
		requested: aMessage trigger isManual.
		
	completionRequest := GtTextEditorCompletionRequest new
		completionStream: completionResult asAsyncStream;
		byteOffset: ((aMessage caretRawOffset + 1 - completionOffset) max: 0);
		documentId: aMessage documentId.
		
	hasCompletionsFuture := completionResult asAsyncStream hasNext map: [ :hasNext |
		hasNext
			ifTrue: [ completionRequest ]
			ifFalse: [ nil ] ].

	completionFuture future: hasCompletionsFuture
]

{ #category : 'event handling' }
GtTextEditorElement >> onEditorTextDeleted: aDeletionReason withMessage: aTextChangedMessage [
	shouldReplicate
		ifFalse: [ ^ self ].

	aDeletionReason start > aDeletionReason end
		ifTrue: [ ^ self ].

	ropeSnapshot := ropeSnapshot delete: aDeletionReason start to: aDeletionReason end.

	self
		dispatchEvent: (BrTextEditorDeletionModificationEvent new
				documentId: aTextChangedMessage documentId;
				indices: ({ aDeletionReason start });
				lengths: ({ aDeletionReason end - aDeletionReason start });
				yourself)
]

{ #category : 'event handling' }
GtTextEditorElement >> onEditorTextInserted: anInsertion withMessage: aTextChangedMessage [
	shouldReplicate
		ifFalse: [ ^ self ].
		
	ropeSnapshot := ropeSnapshot insertItems: anInsertion string at: anInsertion start.

	self
		dispatchEvent: (BrTextEditorInsertionModificationEvent new
				documentId: aTextChangedMessage documentId;
				indices: { anInsertion start };
				strings: { anInsertion string };
				yourself)
]

{ #category : 'private - styling' }
GtTextEditorElement >> onEditorTextStylingRequest: aMessage [
	| textToStyle |

	textToStyle := GtTextEditorTextToStyle new
		setExternalText: aMessage unstyledText
		documentId: aMessage documentId
		theme: self theme;
		attributesRegistry: attributesRegistry.

	GtTextEditorStylingRequestedSignal new
		element: self;
		documentId: aMessage documentId;
		trigger: aMessage trigger;
		textSize: textToStyle size;
		lastStyledDocumentId: (currentStyledText ifNotNil: [ :aText | aText documentId ]);
		emit.
	
	self stylerStrategy
		styleText: textToStyle
		inEditorElement: self
		thenDo: [ :aText | ]
]

{ #category : 'event handling' }
GtTextEditorElement >> onGotFocus: anEvent [
	editorHandle showCursors
]

{ #category : 'event handling' }
GtTextEditorElement >> onLostFocus: anEvent [
	editorHandle hideCursors
]

{ #category : 'layout' }
GtTextEditorElement >> onMeasure: anExtentMeasurementSpec [
	super onMeasure: anExtentMeasurementSpec.
	
	self children accountedByLayout do: [ :eachChild |
		eachChild userData
			at: #editorAdornmentId
			ifPresent: [ :anAdornmentTag |
				editorHandle
					resizeAdornment: anAdornmentTag
					extent: eachChild measuredExtent
			]
	].
	
	heightSpec := anExtentMeasurementSpec heightSpec.
	
	viewportTop := anExtentMeasurementSpec viewport
		ifNotNil: [ :aViewport | aViewport bounds top ].
		
	viewportHeight := anExtentMeasurementSpec viewport
		ifNotNil: [ :aViewport | aViewport bounds height ].

	viewportHeight := heightSpec isUnspecified
		ifTrue: [ viewportHeight ]
		ifFalse: [
			viewportHeight
				ifNil: [ heightSpec size ]
				ifNotNil: [ viewportHeight min: heightSpec size ] ].

	editorHandle
		measureWidth: self measuredWidth
		top: viewportTop
		height: viewportHeight.
		
	editorHeight := editorHandle height.
		
	self measuredExtent: (anExtentMeasurementSpec sizeFor: (self measuredWidth @ editorHeight))
]

{ #category : 'event handling' }
GtTextEditorElement >> onMouseDoublePressEvent: anEvent [
	anEvent consumed: true.

	editorHandle
		selectWordAtVisualPoint: anEvent localPosition
		overwriteSelection: anEvent modifiers isAlt not
]

{ #category : 'event handling' }
GtTextEditorElement >> onMouseDownEvent: anEvent [
	anEvent consumed: true.
	
	anEvent modifiers isAlt
		ifTrue: [ self addCursorAtVisualPoint: anEvent localPosition ]
		ifFalse: [ self moveCursorToVisualPoint: anEvent localPosition ].
		
	self requestFocus
]

{ #category : 'event handling' }
GtTextEditorElement >> onMouseMoveEvent: anEvent [ 
	editorHandle mouseMoveAt: anEvent localPosition
]

{ #category : 'event handling' }
GtTextEditorElement >> onMouseUpEvent: anEvent [
	anEvent consumed: true
]

{ #category : 'event handling' }
GtTextEditorElement >> onMouseWheelEvent: anEvent [
	(self constraints vertical resizer isFitContent
		and: [ self constraints vertical resizer isFitContentLimited not ])
			ifTrue: [ ^ self ].

	editorHandle
		scrollBy: anEvent vector y
		ifScrolled:  [ anEvent consumed: true. ]
		ifAtTopEdge: [ :aResult | ]
		ifAtBottomEdge: [ :aResult ]
]

{ #category : 'hooks - children' }
GtTextEditorElement >> onRemovedFromSceneGraph [
	super onRemovedFromSceneGraph.
	
	editorHandle setRenderThreadWakerThunk: ExternalAddress null.
	
	editorProcess ifNotNil: [ :aProcess | aProcess unregisterEditor: self ].
]

{ #category : 'api - shortcuts' }
GtTextEditorElement >> onShortcutAdded: aNewEditorShortcut [
	self removeShortcutsWithCombination: aNewEditorShortcut combinationForPlatform.
	self addShortcut: aNewEditorShortcut asShortcut
]

{ #category : 'api - shortcuts' }
GtTextEditorElement >> onShortcutRemoved: aPreviousEditorShortcut [
	self removeShortcutsWithCombination: aPreviousEditorShortcut combinationForPlatform
]

{ #category : 'event handling' }
GtTextEditorElement >> onTextInputEvent: anEvent [
	(anEvent text allSatisfy: [ :aCharacter | Unicode isPrintable: aCharacter ])
		ifFalse: [ ^ self ].
	
	anEvent modifiers isPrimaryModifier
		ifTrue: [ ^ self ].
	
	anEvent consumed: true.
  editorHandle insertStringAtCursor: anEvent text
]

{ #category : 'event handling' }
GtTextEditorElement >> onTextStyledEvent: anEvent [
	anEvent afterAction value: anEvent text.
	self styledText: anEvent text
]

{ #category : 'hooks' }
GtTextEditorElement >> onThemeChanged [
	self userData
		at: #textEditorDefaultFont
		ifPresent: [ :aFont | self applyDefaultFont: aFont ].
	self userData
		at: #textEditorDefaultForeground
		ifPresent: [ :aPaint | self applyDefaultForeground: aPaint ].
	(styler notNil and: [ styler affectsText ])
		ifTrue: [ self requestManualStyling ].
	super onThemeChanged
]

{ #category : 'painting' }
GtTextEditorElement >> paintMeAndChildrenOn: aCompositorPainter offset: anOffset [
	"An adornment's offset payload is not released explicitly: its layer passes it to the native side
	only at composition time. It is auto released once garbage collected."

	| viewportOffset textureExtent externalMethods |
	self errorHandler
		with: self
		do: [ self paintOn: aCompositorPainter offset: anOffset ]
		failed: [ :anError | 
			aCompositorPainter canvas fill
				paint: Color lightGray;
				path: self boundsInLocal;
				draw ].

	viewportOffset := 0 @ (viewportTop ifNil: [ 0.0 ]).

	textureExtent := self extent - viewportOffset.
	(textureExtent x > 10000 or: [ textureExtent y > 10000 ]) ifTrue: [ ^ self ].

	externalMethods := GtTextEditorExternalMethods current.

	aCompositorPainter
		pushLayer: (BlCompositionOffsetLayer new
				offset: anOffset + viewportOffset;
				addLayer: (BlCompositionBorrowedTextureLayer new
						extent: textureExtent;
						callback: externalMethods drawFn;
						payload: editorHandle))
		offset: anOffset
		bounds: self invalidationBounds
		compositing: BlCompositingSeparateLayerMode uniqueInstance
		thenPaint: [ :aNewPainter :aNewOffset |  ].

	aCompositorPainter
		pushChildren: self children sortedByElevation
		offset: anOffset
		compositing: BlCompositingSeparateLayerMode uniqueInstance
		thenPaint: [ :aChildElement :aChildPainter :aChildOffset | 
			aChildElement userData
				at: #editorAdornmentId
				ifPresent: [ :anAdornmentTag | 
					aChildPainter
						pushLayer: (BlCompositionDynamicOffsetLayer new
								setOffsetFn: externalMethods offsetFn
								payload: (GtTextEditorAdornmentDynamicOffsetPayload
										fromEditorHandle: editorHandle
										adornmentTag: anAdornmentTag)
								cloneFn: externalMethods payloadCloneFn
								freeFn: externalMethods payloadFreeFn)
						offset: aChildOffset - aChildElement position
						bounds: self invalidationBounds
						compositing: aChildElement compositingMode
						thenPaint: [ :aNewPainter :aNewOffset | aChildElement fullPaintOn: aNewPainter offset: aNewOffset ] ] ]
]

{ #category : 'api - editing' }
GtTextEditorElement >> pasteAtCarets [
	editorHandle pasteAtCarets
]

{ #category : 'private' }
GtTextEditorElement >> pollEditorMessages [
	[ 
		messagesQueue
			pollMessageDuring: [ :aMessage | aMessage sendTo: self ]
			ifAbsent: [ ^ self ]
	] repeat
]

{ #category : 'api - events' }
GtTextEditorElement >> pollEditorMessagesRequest [
	messagesQueueUpdater requestUpdate
]

{ #category : 'styling' }
GtTextEditorElement >> privateDoStyleTextAndAfterDo: aBlock [
	"Actually trigger a text styler"
	
	(BlTextStylerRequestedSignal new element: self) emit.
	
	self stylerStrategy
		styleTextInEditorElement: self
		thenDo: aBlock
]

{ #category : 'private' }
GtTextEditorElement >> privateEditorHandle [
	^ editorHandle
]

{ #category : 'private' }
GtTextEditorElement >> privateRequestEditorAction: aBlock [
	| nextId |
	
	nextId := UniqueActionIdGenerator generateUniqueId.
	pendingActions at: nextId put: aBlock.
	editorHandle requestEditorAction: nextId
]

{ #category : 'private' }
GtTextEditorElement >> privateScrollPageDown [
	editorHandle
		scrollPageDownIfScrolled: [ ]
		ifAtTopEdge: [ :result | ]
		ifAtBottomEdge: [ :result | ]
]

{ #category : 'private' }
GtTextEditorElement >> privateScrollPageUp [
	editorHandle
		scrollPageUpIfScrolled: [ ]
		ifAtTopEdge: [ :result | ]
		ifAtBottomEdge: [ :result | ]
]

{ #category : 'api - editing' }
GtTextEditorElement >> redo [
	editorHandle redo
]

{ #category : 'api - attributes' }
GtTextEditorElement >> removeAdornmentAttribute: anAdornmentAttribute [
	attributesRegistry
		findAttributeTag: anAdornmentAttribute
		ifFound: [ :attributeTagToRemove | self removeAttributeTagged: attributeTagToRemove ]
]

{ #category : 'event handling' }
GtTextEditorElement >> removeAdornmentElementsWithTags: removedTags [
	| removedElements |
	removedElements := self children
			select: [ :eachChild | 
				eachChild userData
					at: #editorAdornmentId
					ifPresent: [ :anAdornmentTag | removedTags includes: anAdornmentTag ]
					ifAbsent: [ false ] ].

	self removeChildren: removedElements
]

{ #category : 'api - attributes' }
GtTextEditorElement >> removeAttributeTagged: anAttributeTag [
	editorHandle removeAttributeTagged: anAttributeTag.

	GtTextEditorRemoveAttributeTaggedSignal new
		attributeTag: anAttributeTag;
		emit
]

{ #category : 'api - attributes' }
GtTextEditorElement >> removeAttributeTagged: anAttributeTag overMarker: aMarkerAttribute [
	attributesRegistry
		findAttributeTag: aMarkerAttribute
		ifFound: [ :aRustMarkerTag | 
			editorHandle removeAttributeTagged: anAttributeTag overMarkerTag: aRustMarkerTag.

			GtTextEditorRemoveAttributeTaggedOverMarkerSignal new
				attributeTag: anAttributeTag;
				markerAttribute: aMarkerAttribute;
				markerTag: aRustMarkerTag;
				emit ]
]

{ #category : 'api - shortcuts' }
GtTextEditorElement >> removeEditorShortcut: aBrTextEditorShortcut [
	shortcuts
		remove: aBrTextEditorShortcut
		ifFound: [ :aPreviousShortcut | self onShortcutRemoved: aPreviousShortcut ]
]

{ #category : 'removing' }
GtTextEditorElement >> removeEditorShortcuts: aCollectionOfShortcuts [ 
	aCollectionOfShortcuts
		do: [ :eachShortcut | self removeEditorShortcut: eachShortcut ]
]

{ #category : 'api - highlighting' }
GtTextEditorElement >> removeHighlightsWithId: aStringId [
	editorHandle removeHighlightsWithId: aStringId
]

{ #category : 'layout' }
GtTextEditorElement >> requestLayout: aSourceElement [
	| shouldStopRequest |
	shouldStopRequest := super requestLayout: aSourceElement.
	shouldStopRequest
		ifFalse: [ GtTextEditorRequestLayoutSignal new
				sourceElement: aSourceElement;
				emit ].
				
	^ shouldStopRequest
]

{ #category : 'styling' }
GtTextEditorElement >> requestManualStyling [
	editorHandle requestStyling: GtTextEditorStylingTrigger Manual
]

{ #category : 'accessing' }
GtTextEditorElement >> resetCompletionStrategy [
	completionStrategy := self defaultCompletionStrategy
]

{ #category : 'api - save state' }
GtTextEditorElement >> restoreState: aMemento [
	aMemento restoreStateOfNewEditor: self
]

{ #category : 'todo' }
GtTextEditorElement >> restoreText: aBlRunRopedText [ 
	self text: aBlRunRopedText
]

{ #category : 'api - selection' }
GtTextEditorElement >> selectAll [
	editorHandle selectAll
]

{ #category : 'api - selection' }
GtTextEditorElement >> selectedStringAndIntervalDo: aSelectedTextBlock orCursorPositionDo: aCursorTextPositionBlock [
	"If a text is selected, evaluate aSelectedTextBlock, aCursorTextPositionBlock otherwise.
	- aSelectedTextBlock have three optional parameters [ :aSelectedString :aSelectedInterval :aTextSize :aDocumentId :aCaretOffset | ],
	- aCursorTextPositionBlock has two optional parameters [ :aStringPosition :aTextSize :aDocumentId :aCaretOffset | ]."
	
	self
		privateRequestEditorAction: [ :aState | 
			aState
				selectedStringDo: [ :aSelectedString |
					| aTextSize aDocumentId |
					aTextSize := aState textSize.
					aDocumentId := aState documentId.
					aSelectedTextBlock valueWithEnoughArguments: {
						aSelectedString.
						aState selectionInterval.
						aState textSize.
						aDocumentId.
						aState caretOffset } ]
				ifAbsent: [ | aStringPosition aTextSize aDocumentId aCaretOffset |
					aCaretOffset := aState caretOffset.
					aStringPosition := aCaretOffset max: 1.
					aTextSize := aState textSize.
					aDocumentId := aState documentId.
					aCursorTextPositionBlock valueWithEnoughArguments: { 
						aStringPosition. 
						aTextSize. 
						aDocumentId. 
						aCaretOffset } ] ]
]

{ #category : 'private' }
GtTextEditorElement >> sendDefaultFontName: aFontFamilyName [
	<return: #Boolean>
	(self userData at: #textEditorSentFontName ifAbsent: [ nil ]) = aFontFamilyName
		ifTrue: [ ^ false ].
	self userData at: #textEditorSentFontName put: aFontFamilyName.
	editorHandle defaultFontName: aFontFamilyName.
	^ true
]

{ #category : 'private' }
GtTextEditorElement >> sendDefaultFontSize: aFontSize [
	<return: #Boolean>
	(self userData at: #textEditorSentFontSize ifAbsent: [ nil ]) = aFontSize
		ifTrue: [ ^ false ].
	self userData at: #textEditorSentFontSize put: aFontSize.
	editorHandle defaultFontSize: aFontSize.
	^ true
]

{ #category : 'styling' }
GtTextEditorElement >> styleText [
	self
		deprecated: 'Use #requestManualStyling instead.'
		transformWith: '`@receiver styleText' -> '`@receiver requestManualStyling'.

	self requestManualStyling
]

{ #category : 'styling' }
GtTextEditorElement >> styleTextAndAfterDo: aBlock [
	"For explicit manual styling, there is #requestManualStyling.
	We will not support the after block argument.
	I see two cases that use the after block:
	- `BrEditor>>#installValidatorsFor:`."

	self requestManualStyling.
	self flag: #TODO.
	GtJustContextStackSignal emit
]

{ #category : 'private - styling' }
GtTextEditorElement >> styledText: aTextToStyle [
	currentStyledText := aTextToStyle.

	self flag: #TODO.
	"questionable use of the global attributes registry! What should we do when the styled text is rejected because of the wrong document id"
	
	GtTextEditorStyledTextAppliedSignal new
		element: self;
		documentId: aTextToStyle documentId;
		textSize: aTextToStyle size;
		emit.

	aTextToStyle
		asGtTextEditorText: attributesRegistry
		forTheme: self theme
		during: [ :textEditorText |
			editorHandle
				styledText: textEditorText
				documentId: aTextToStyle documentId ]
]

{ #category : 'api - attributes' }
GtTextEditorElement >> styledTextAttributesDo: aBlock [
	"Iterate styled text attributes. 
	`aBlock` have two optional parameters [ :allAttributes :eachPosition | ].
	
	Note: Currently, eachPosition is not provided."

	attributesRegistry attributes do: [ :eachAttribute |
		aBlock cull: { eachAttribute } cull: 0 ].

	currentStyledText ifNil: [ ^ self ].
	"The text does not implements iterator."
	self flag: #TODO.
	true ifTrue: [ ^ self ].

	currentStyledText attributesDo: aBlock
]

{ #category : 'styling' }
GtTextEditorElement >> styler [
	^ styler
]

{ #category : 'styling' }
GtTextEditorElement >> styler: aStyler [
	styler = aStyler ifTrue: [ ^ self ].

	styler := aStyler.

	self requestManualStyling.
]

{ #category : 'styling' }
GtTextEditorElement >> stylerStrategy [
	^ stylerStrategy
]

{ #category : 'accessing' }
GtTextEditorElement >> text [
	^ shouldReplicate
		ifTrue: [ BlRunRopedText rope: ropeSnapshot ]
		ifFalse: [ self unstyledText asRopedText ]
]

{ #category : 'accessing' }
GtTextEditorElement >> text: aBlText [
	aBlText
		asGtTextEditorText: attributesRegistry
		forTheme: self theme
		during: [ :textEditorText | 
			GtTextEditorTextSetSignal new
				element: self;
				sourceDocumentId: aBlText documentId;
				sourceTextSize: aBlText size;
				targetDocumentId: textEditorText documentId;
				emit.
			editorHandle text: textEditorText ]
]

{ #category : 'api - editing' }
GtTextEditorElement >> undo [
	editorHandle undo
]

{ #category : 'api - editing' }
GtTextEditorElement >> unindent [
	editorHandle unindent
]

{ #category : 'styling' }
GtTextEditorElement >> unstyledText [
	self flag: #TODO.
	
	^ editorHandle unstyledText
]
