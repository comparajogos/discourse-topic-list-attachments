# frozen_string_literal: true

# name: discourse-topic-list-attachments
# about: Adds the first post's file attachments to topic list items for topics with selected tags.
# meta_topic_id: TODO
# version: 0.0.1
# authors: Compara Jogos
# url: https://github.com/comparajogos/discourse-topic-list-attachments
# required_version: 2.7.0

enabled_site_setting :topic_list_attachments_enabled

module ::DiscourseTopicListAttachments
  PLUGIN_NAME = "discourse-topic-list-attachments"
end

require_relative "lib/discourse_topic_list_attachments/engine"

after_initialize do
  add_to_class(:topic, :list_attachments) { @list_attachments }
  add_to_class(:topic, :list_attachments=) { |value| @list_attachments = value }

  TopicList.on_preload do |topics, _topic_list|
    if SiteSetting.topic_list_attachments_enabled
      DiscourseTopicListAttachments::Preloader.call(topics)
    end
  end

  add_to_serializer(
    :topic_list_item,
    :attachments,
    include_condition: -> { !object.list_attachments.nil? },
  ) { object.list_attachments }
end
