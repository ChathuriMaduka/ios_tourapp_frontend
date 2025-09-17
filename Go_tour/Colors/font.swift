// font.swift
import SwiftUI

extension Font {
    // MARK: - Main Titles
    static let appMainTitleBold    = Font.system(size: 17, weight: .bold, design: .default)
    static let appMainTitleSemibold = Font.system(size: 17, weight: .semibold, design: .default)
    static let appMainTitleRegular = Font.system(size: 17, weight: .regular, design: .default)
    
    static let appSecondaryTitleBold    = Font.system(size: 16, weight: .bold, design: .default)
    static let appSecondaryTitleSemibold = Font.system(size: 16, weight: .semibold, design: .default)
    static let appSecondaryTitleRegular = Font.system(size: 16, weight: .regular, design: .default)
    
    // MARK: - Input / Body
    static let appInputValueBold    = Font.system(size: 14, weight: .bold, design: .default)
    static let appInputValueSemibold = Font.system(size: 14, weight: .semibold, design: .default)
    static let appInputValueRegular = Font.system(size: 14, weight: .regular, design: .default)
    
    // MARK - Buttons
    static let appButtonTitle = Font.system(size: 16, weight: .semibold, design: .default)
    
    // MARK: - Extra (optional, if you still want system categories)
    static let appCaption = Font.system(size: 12, weight: .regular, design: .default)
    static let appCaptionBold = Font.system(size: 12, weight: .bold, design: .default)
}
