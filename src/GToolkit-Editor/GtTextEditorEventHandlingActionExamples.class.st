Class {
	#name : 'GtTextEditorEventHandlingActionExamples',
	#superclass : 'Object',
	#category : 'GToolkit-Editor-Examples',
	#package : 'GToolkit-Editor',
	#tag : 'Examples'
}

{ #category : 'examples' }
GtTextEditorEventHandlingActionExamples >> removeAttributeOverMarkerAction [
	"The attribute tags are integers. Rust must not read them as pointers."

	<gtExample>
	<return: #Boolean>
	^ GtTextEditorEventHandlingAction
		removeAttribute: 57
		overMarker: 58
		during: [ :anAction | 
			self assert: anAction isNull not.
			true ]
]
