class Arroyo::PostSale::LabelService
  def self.clear_resolved(conversation)
    setting = Arroyo::Setting.for(conversation.account)
    label = setting.manual_follow_up_label

    conversation.reload.with_lock do
      purchases = Arroyo::PostSalePurchase.where(conversation: conversation)
      next if Arroyo::FollowUp.exists?(purchase: purchases, manual_status: 'pending')
      next unless conversation.label_list.include?(label)

      conversation.update_labels(conversation.label_list - [label])
    end
  end
end
