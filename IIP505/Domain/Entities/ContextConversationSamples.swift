//
//  ContextConversation+Samples.swift
//  IIP505
//
//  Created by Dux Nham on 18/5/26.
//

import Foundation

private func placeholderScenarios(topicId: String) -> [ConversationScenario] {
    [
        ConversationScenario(id: "\(topicId)-scn-1", title: "Tech company HR phone screen", levels: CEFRLevel.allCases),
        ConversationScenario(id: "\(topicId)-scn-2", title: "Startup marketing job interview", levels: CEFRLevel.allCases),
        ConversationScenario(id: "\(topicId)-scn-3", title: "Salary negotiation with HR", levels: CEFRLevel.allCases)
    ]
}

extension ContextConversation {
    static let previewSamples: [ContextConversation] = [
        // MARK: Work
        ContextConversation(
            id: "ctx-work",
            name: "Work",
            imageURL: "img_context_work",
            color: "E3994F",
            topics: [
                ConversationTopic(id: "topic-work-hr",           title: "HR & Recruitment",        scenarios: placeholderScenarios(topicId: "topic-work-hr")),
                ConversationTopic(id: "topic-work-meetings",      title: "Meetings & Presentations", scenarios: placeholderScenarios(topicId: "topic-work-meetings")),
                ConversationTopic(id: "topic-work-emails",        title: "Emails & Communication",   scenarios: placeholderScenarios(topicId: "topic-work-emails")),
                ConversationTopic(id: "topic-work-performance",   title: "Performance & Feedback",   scenarios: placeholderScenarios(topicId: "topic-work-performance")),
                ConversationTopic(id: "topic-work-remote",        title: "Remote Work & Teamwork",   scenarios: placeholderScenarios(topicId: "topic-work-remote"))
            ]
        ),

        // MARK: Finance
        ContextConversation(
            id: "ctx-finance",
            name: "Finance",
            imageURL: "img_context_finance",
            color: "6EAC80",
            topics: [
                ConversationTopic(id: "topic-finance-banking",    title: "Banking & Accounts",  scenarios: placeholderScenarios(topicId: "topic-finance-banking")),
                ConversationTopic(id: "topic-finance-budgeting",  title: "Budgeting & Saving",  scenarios: placeholderScenarios(topicId: "topic-finance-budgeting")),
                ConversationTopic(id: "topic-finance-investing",  title: "Investing & Stocks",  scenarios: placeholderScenarios(topicId: "topic-finance-investing")),
                ConversationTopic(id: "topic-finance-insurance",  title: "Insurance & Loans",   scenarios: placeholderScenarios(topicId: "topic-finance-insurance")),
                ConversationTopic(id: "topic-finance-tax",        title: "Tax & Filing",        scenarios: placeholderScenarios(topicId: "topic-finance-tax"))
            ]
        ),

        // MARK: Health
        ContextConversation(
            id: "ctx-health",
            name: "Health",
            imageURL: "img_context_health",
            color: "16AFC2",
            topics: [
                ConversationTopic(id: "topic-health-doctor",    title: "Doctor Visits",       scenarios: placeholderScenarios(topicId: "topic-health-doctor")),
                ConversationTopic(id: "topic-health-pharmacy",  title: "Pharmacy & Medicine", scenarios: placeholderScenarios(topicId: "topic-health-pharmacy")),
                ConversationTopic(id: "topic-health-mental",    title: "Mental Wellness",     scenarios: placeholderScenarios(topicId: "topic-health-mental")),
                ConversationTopic(id: "topic-health-diet",      title: "Diet & Nutrition",    scenarios: placeholderScenarios(topicId: "topic-health-diet")),
                ConversationTopic(id: "topic-health-exercise",  title: "Exercise & Recovery", scenarios: placeholderScenarios(topicId: "topic-health-exercise"))
            ]
        ),

        // MARK: Hobby
        ContextConversation(
            id: "ctx-hobby",
            name: "Hobby",
            imageURL: "img_context_hobby",
            color: "B47FCD",
            topics: [
                ConversationTopic(id: "topic-hobby-sports",   title: "Sports & Fitness",    scenarios: placeholderScenarios(topicId: "topic-hobby-sports")),
                ConversationTopic(id: "topic-hobby-music",    title: "Music & Arts",        scenarios: placeholderScenarios(topicId: "topic-hobby-music")),
                ConversationTopic(id: "topic-hobby-reading",  title: "Reading & Writing",   scenarios: placeholderScenarios(topicId: "topic-hobby-reading")),
                ConversationTopic(id: "topic-hobby-gaming",   title: "Gaming & Technology", scenarios: placeholderScenarios(topicId: "topic-hobby-gaming")),
                ConversationTopic(id: "topic-hobby-cooking",  title: "Cooking as a Hobby",  scenarios: placeholderScenarios(topicId: "topic-hobby-cooking"))
            ]
        ),

        // MARK: Learning
        ContextConversation(
            id: "ctx-learning",
            name: "Learning",
            imageURL: "img_context_learning",
            color: "58A1DC",
            topics: [
                ConversationTopic(id: "topic-learning-classroom",  title: "Classroom & Study",     scenarios: placeholderScenarios(topicId: "topic-learning-classroom")),
                ConversationTopic(id: "topic-learning-online",     title: "Online Courses",         scenarios: placeholderScenarios(topicId: "topic-learning-online")),
                ConversationTopic(id: "topic-learning-language",   title: "Language Learning",      scenarios: placeholderScenarios(topicId: "topic-learning-language")),
                ConversationTopic(id: "topic-learning-research",   title: "Research & Writing",     scenarios: placeholderScenarios(topicId: "topic-learning-research")),
                ConversationTopic(id: "topic-learning-exams",      title: "Exams & Assessments",    scenarios: placeholderScenarios(topicId: "topic-learning-exams"))
            ]
        ),

        // MARK: Travel
        ContextConversation(
            id: "ctx-travel",
            name: "Travel",
            imageURL: "img_context_travel",
            color: "6DB286",
            topics: [
                ConversationTopic(id: "topic-travel-airport",    title: "Airport & Immigration",      scenarios: placeholderScenarios(topicId: "topic-travel-airport")),
                ConversationTopic(id: "topic-travel-dining",     title: "Dining Abroad",              scenarios: placeholderScenarios(topicId: "topic-travel-dining")),
                ConversationTopic(id: "topic-travel-hotel",      title: "Hotel & Accommodation",      scenarios: placeholderScenarios(topicId: "topic-travel-hotel")),
                ConversationTopic(id: "topic-travel-transport",  title: "Transport & Directions",     scenarios: placeholderScenarios(topicId: "topic-travel-transport")),
                ConversationTopic(id: "topic-travel-sightseeing",title: "Sightseeing & Tourism",      scenarios: placeholderScenarios(topicId: "topic-travel-sightseeing"))
            ]
        ),

        // MARK: Social Media
        ContextConversation(
            id: "ctx-social-media",
            name: "Social Media",
            imageURL: "img_context_social_media",
            color: "D97E96",
            topics: [
                ConversationTopic(id: "topic-social-creating",   title: "Creating Content",         scenarios: placeholderScenarios(topicId: "topic-social-creating")),
                ConversationTopic(id: "topic-social-engaging",   title: "Engaging with Posts",      scenarios: placeholderScenarios(topicId: "topic-social-engaging")),
                ConversationTopic(id: "topic-social-following",  title: "Building a Following",     scenarios: placeholderScenarios(topicId: "topic-social-following")),
                ConversationTopic(id: "topic-social-safety",     title: "Online Safety & Privacy",  scenarios: placeholderScenarios(topicId: "topic-social-safety")),
                ConversationTopic(id: "topic-social-influencer", title: "Influencer & Brand Deals", scenarios: placeholderScenarios(topicId: "topic-social-influencer"))
            ]
        ),

        // MARK: Daily Life
        ContextConversation(
            id: "ctx-daily-life",
            name: "Daily Life",
            imageURL: "img_context_daily_life",
            color: "DBAC7B",
            topics: [
                ConversationTopic(id: "topic-daily-shopping",      title: "Shopping & Errands",       scenarios: placeholderScenarios(topicId: "topic-daily-shopping")),
                ConversationTopic(id: "topic-daily-cooking",       title: "Cooking & Eating",          scenarios: placeholderScenarios(topicId: "topic-daily-cooking")),
                ConversationTopic(id: "topic-daily-home",          title: "Home & Chores",             scenarios: placeholderScenarios(topicId: "topic-daily-home")),
                ConversationTopic(id: "topic-daily-neighbourhood", title: "Neighbourhood & Services",  scenarios: placeholderScenarios(topicId: "topic-daily-neighbourhood")),
                ConversationTopic(id: "topic-daily-time",          title: "Time & Scheduling",         scenarios: placeholderScenarios(topicId: "topic-daily-time"))
            ]
        )
    ]
}
