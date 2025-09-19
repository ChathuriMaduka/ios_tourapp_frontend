//
//  CustomTabBar.swift
//  Go_tour
//
//  Created by Chathuri Maduka on 2025-09-18.
//


import SwiftUI

extension CGFloat {
    static let customTabBarHeight: CGFloat = 60
}

struct CustomTabBar: View {
    @Binding var selectedTab: Int
    @Binding var navigationPath: NavigationPath
    
    var body: some View {
        HStack(spacing: 0) {
           
            TabBarButton(
                icon: "house.fill",
                title: "Home",
                isSelected: selectedTab == 0
            ) {
                selectedTab = 0
                navigationPath = NavigationPath() // Reset navigation when switching tabs
            }
            
          
            TabBarButton(
                icon: "map",
                title: "Map",
                isSelected: selectedTab == 1
            ) {
                selectedTab = 1
                navigationPath = NavigationPath()
            }
            
           
            TabBarButton(
                icon: "magnifyingglass",
                title: "Explore",
                isSelected: selectedTab == 2
            ) {
                selectedTab = 2
                navigationPath = NavigationPath()
            }
            
        
            TabBarButton(
                icon: "suitcase.fill",
                title: "Trips",
                isSelected: selectedTab == 3
            ) {
                selectedTab = 3
                navigationPath = NavigationPath()
            }
            
       
            TabBarButton(
                icon: "person.fill",
                title: "Profile",
                isSelected: selectedTab == 4
            ) {
                selectedTab = 4
                navigationPath = NavigationPath()
            }
        }
        .padding(.vertical, 4)
        .padding(.horizontal, 8)
        .background(Color.appWhite)
        .cornerRadius(20)
    }
}


struct TabBarButton: View {
    let icon: String
    let title: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 18))
                    .foregroundColor(isSelected ? Color.appSignup : Color.appDarkGray)
                
                Text(title)
                    .font(.system(size: 8, weight: .medium))
                    .foregroundColor(isSelected ? Color.appSignup : Color.appDarkGray)
            }
            .frame(maxWidth: .infinity)
        }
    }
}
