namespace :activity_pub do
  desc "Deliver pending ActivityPub messages until interrupted"
  task deliver: :environment do
    running = true
    Signal.trap("INT") { running = false }
    Signal.trap("TERM") { running = false }

    while running
      sleep 1 unless ActivityPubDelivery.deliver_next
    end
  end
end
